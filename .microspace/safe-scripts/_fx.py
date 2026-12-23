"""
helpers shared by the fx-* safe scripts; every command runs in the microspace root
"""

import os
import subprocess

from dataclasses import dataclass
from pathlib     import Path
from typing      import Any


APP = "fx-window-manager"


@dataclass(frozen=True)
class Variant:
    """
    one of the two bundles scripts/build-app.py builds from the same binary
    """

    name:        str
    development: bool

    @property
    def bundle(self) -> Path:
        return microspace_root() / f"build/{self.name}.app"

    @property
    def process_pattern(self) -> str:
        # pkill -f matches the whole command line; the installed app's path
        # never contains "-dev.app", so each variant stops only its own copies.
        return f"/{self.name}.app/Contents/MacOS/{APP}"


# The app Homebrew installs, built for a release.
PRODUCTION = Variant(name=APP, development=False)

# The build fx-run tries: its own name, bundle ID and log, so macOS keeps its
# Accessibility permission apart from the installed app's.
DEVELOPMENT = Variant(name=f"{APP}-dev", development=True)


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
    # The repo's own build script, which the release workflow runs too, so the
    # laptop and GitHub build the bundle the same way.
    run("uv", "run", "--script", "scripts/build-app.py", *(["--development"] if variant.development else []))
    return variant.bundle


def stop_running(variant: Variant) -> None:
    # SIGTERM, which the app logs as a shut-down. pkill exits 1 when nothing
    # matched, which is fine: there is nothing to stop.
    subprocess.run(["pkill", "-TERM", "-f", variant.process_pattern], check=False)


def run(*args: str, **kwargs: Any) -> None:
    result = subprocess.run(list(args), cwd=microspace_root(), check=False, **kwargs)

    if result.returncode != 0:
        raise SystemExit(result.returncode)
