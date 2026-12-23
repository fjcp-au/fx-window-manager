"""
helpers shared by the fx-* safe scripts; every command runs in the microspace root
"""

import os
import plistlib
import shutil
import subprocess
import sys

from dataclasses import dataclass
from pathlib     import Path
from typing      import Any


APP         = "fx-window-manager"
CERTIFICATE = '"fx-window-manager"'


@dataclass(frozen=True)
class Variant:
    """
    one of the two bundles the scripts build from the same binary
    """

    name:      str
    bundle_id: str

    @property
    def bundle(self) -> Path:
        return Path(f"build/{self.name}.app")

    @property
    def process_pattern(self) -> str:
        # pkill -f matches the whole command line; the installed app's path
        # never contains "-dev.app", so each variant stops only its own copies.
        return f"/{self.name}.app/Contents/MacOS/{APP}"


# The app Homebrew installs, built for a release.
PRODUCTION = Variant(name=APP,          bundle_id="au.fjcp.fx-window-manager")

# The build fx-run tries: its own name, bundle ID and log, so macOS keeps its
# Accessibility permission apart from the installed app's.
DEVELOPMENT = Variant(name=f"{APP}-dev", bundle_id="au.fjcp.fx-window-manager.dev")


def microspace_root() -> Path:
    if from_env := os.environ.get("MICA_MICROSPACE_ROOT"):
        return Path(from_env)

    # Running by hand: the scripts live at <root>/.microspace/safe-scripts/.
    derived = Path(__file__).resolve().parent.parent.parent
    if (derived / ".microspace").is_dir():
        return derived

    raise SystemExit(
        "ERROR: MICA_MICROSPACE_ROOT is not set and this script is not in its "
        "expected place; set MICA_MICROSPACE_ROOT to the repo's root directory"
    )


def build_bundle(variant: Variant) -> Path:
    run("swift", "build", "-c", "release")

    root     = microspace_root()
    bundle   = root / variant.bundle
    contents = bundle / "Contents"
    binary   = contents / f"MacOS/{APP}"

    # Rebuilt from nothing, so a file dropped from the bundle doesn't linger.
    shutil.rmtree(bundle, ignore_errors=True)
    (contents / "MacOS").mkdir(parents=True)
    (contents / "Resources").mkdir(parents=True)

    shutil.copy(root / f".build/release/{APP}", binary)

    # Debug symbols and local symbols name the build machine's folders.
    run_quiet("strip", "-S", "-x", str(binary))

    write_info_plist(root / "Resources/Info.plist", contents / "Info.plist", variant)

    # The icon is drawn in code, so it is written on every build rather than stored.
    run_quiet(str(root / f".build/release/{APP}-icon"), str(contents / "Resources/AppIcon.icns"))

    codesign_bundle(bundle)
    return bundle


def write_info_plist(source: Path, target: Path, variant: Variant) -> None:
    info = plistlib.loads(source.read_bytes())
    info["CFBundleIdentifier"] = variant.bundle_id
    info["CFBundleName"]       = variant.name
    target.write_bytes(plistlib.dumps(info))


def codesign_bundle(bundle: Path) -> None:
    # macOS ties the Accessibility permission to the code signature. An ad-hoc
    # signature changes on every build, which would lose the permission each
    # time; a certificate's doesn't. The certificate is self-signed, so the
    # signature names no person.
    run_quiet("codesign", "--force", "--sign", signing_identity(), str(bundle))


def signing_identity() -> str:
    result = subprocess.run(
        ["security", "find-identity", "-v", "-p", "codesigning"],
        capture_output = True,
        text           = True,
        check          = False,
    )

    # Each line reads:  1) <SHA-1 hash> "fx-window-manager"
    if hashes := [line.split()[1] for line in result.stdout.splitlines() if line.endswith(CERTIFICATE)]:
        return hashes[0]

    raise SystemExit(
        f"ERROR: no trusted code-signing identity named {CERTIFICATE} in the keychain; "
        "make it with scripts/make-signing-certificate.py, or import the .p12 exported "
        "on the other Mac, then build again"
    )


def stop_running(variant: Variant) -> None:
    # SIGTERM, which the app logs as a shut-down. pkill exits 1 when nothing
    # matched, which is fine: there is nothing to stop.
    subprocess.run(["pkill", "-TERM", "-f", variant.process_pattern], check=False)


def run(*args: str, **kwargs: Any) -> None:
    result = subprocess.run(list(args), cwd=microspace_root(), check=False, **kwargs)

    if result.returncode != 0:
        raise SystemExit(result.returncode)


def run_quiet(*args: str) -> None:
    result = subprocess.run(list(args), cwd=microspace_root(), check=False, capture_output=True)

    if result.returncode != 0:
        sys.stderr.write(result.stderr.decode(errors="replace"))
        raise SystemExit(result.returncode)
