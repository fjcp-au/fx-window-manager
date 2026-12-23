#!/usr/bin/env -S uv run --script
"""
build fx-window-manager.app (or the development fx-window-manager-dev.app) into build/, signed and checked;
the one way to build the bundle, used by the fx-build and fx-run scripts and by the release workflow
"""

import argparse
import plistlib
import shutil
import subprocess
import sys

from dataclasses import dataclass
from pathlib     import Path
from typing      import Self


APP         = "fx-window-manager"
CERTIFICATE = "fx-window-manager"
ROOT        = Path(__file__).resolve().parent.parent


@dataclass(frozen=True)
class Variant:
    """
    one of the two bundles built from the same binary
    """

    name:      str
    bundle_id: str

    @classmethod
    def from_development(cls, development: bool) -> Self:
        # The development copy has its own name, bundle ID and log, so macOS
        # keeps its Accessibility permission apart from the installed app's.
        return cls(f"{APP}-dev", "au.fjcp.fx-window-manager.dev") if development else cls(APP, "au.fjcp.fx-window-manager")

    @property
    def bundle(self) -> Path:
        return ROOT / f"build/{self.name}.app"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--development", action="store_true", help="build fx-window-manager-dev.app, the copy fx-run tries")
    arguments = parser.parse_args()

    print(f"built {build_bundle(Variant.from_development(arguments.development))}")


def build_bundle(variant: Variant) -> Path:
    identity = signing_identity()
    run("swift", "build", "-c", "release")

    contents = variant.bundle / "Contents"
    binary   = contents / f"MacOS/{APP}"

    # Rebuilt from nothing, so a file dropped from the bundle doesn't linger.
    shutil.rmtree(variant.bundle, ignore_errors=True)
    (contents / "MacOS").mkdir(parents=True)
    (contents / "Resources").mkdir(parents=True)

    shutil.copy(ROOT / f".build/release/{APP}", binary)

    # Debug symbols and local symbols name the build machine's folders.
    run("strip", "-S", "-x", str(binary))

    write_info_plist(ROOT / "Resources/Info.plist", contents / "Info.plist", variant)

    # The icon is drawn in code, so it is written on every build rather than stored.
    run(str(ROOT / f".build/release/{APP}-icon"), str(contents / "Resources/AppIcon.icns"))

    # macOS ties the Accessibility permission to the code signature. An ad-hoc
    # signature changes on every build, which would lose the permission each
    # time; a certificate's doesn't. The certificate is self-signed, so the
    # signature names no person.
    run("codesign", "--force", "--sign", identity, str(variant.bundle))

    check_bundle(variant.bundle, binary)
    return variant.bundle


def check_bundle(bundle: Path, binary: Path) -> None:
    run("codesign", "--verify", "--strict", str(bundle))

    details = subprocess.run(["codesign", "-dvv", str(bundle)], capture_output=True, text=True, check=False)
    if f"Authority={CERTIFICATE}" not in details.stderr.splitlines():
        raise SystemExit(f'ERROR: {bundle.name} is not signed by the "{CERTIFICATE}" certificate')

    # The app is public: a home folder's path would name whoever built it.
    if "/Users/" in subprocess.run(["strings", str(binary)], capture_output=True, text=True, check=True).stdout:
        raise SystemExit(f"ERROR: {binary.name} names a home folder (/Users/...)")


def write_info_plist(source: Path, target: Path, variant: Variant) -> None:
    info = plistlib.loads(source.read_bytes())
    info["CFBundleIdentifier"] = variant.bundle_id
    info["CFBundleName"]       = variant.name
    target.write_bytes(plistlib.dumps(info))


def signing_identity() -> str:
    found = subprocess.run(["security", "find-identity", "-v", "-p", "codesigning"], capture_output=True, text=True, check=False)

    # Each line reads:  1) <SHA-1 hash> "fx-window-manager"
    if hashes := [line.split()[1] for line in found.stdout.splitlines() if line.endswith(f'"{CERTIFICATE}"')]:
        return hashes[0]

    raise SystemExit(
        f'ERROR: no trusted code-signing identity named "{CERTIFICATE}" in the keychain; '
        "make it with scripts/make-signing-certificate.py, or import the .p12 exported "
        "on another Mac, then build again"
    )


def run(*args: str) -> None:
    if (result := subprocess.run(list(args), cwd=ROOT, check=False)).returncode != 0:
        sys.exit(result.returncode)


if __name__ == "__main__":
    main()
