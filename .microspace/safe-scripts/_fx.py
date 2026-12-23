"""
helpers shared by the fx-* safe scripts; every command runs in the microspace root;
by default the work is GitHub's (Felix, 2026-12-23: to take the load off the laptop), here with local
"""

import argparse
import os
import shutil
import subprocess
import tempfile
import time

from dataclasses import dataclass
from pathlib     import Path
from typing      import Any


APP        = "fx-window-manager"
REPOSITORY = "fjcp-au/fx-window-manager"
WORKFLOW   = "test.yml"

# The paths whose change starts the test run; keep them the same as the push paths in .github/workflows/test.yml.
BUILD_PATHS = ("Package.swift", "Package.resolved", "Sources", "Tests", "Resources", "scripts", ".github/workflows/test.yml", ".github/actions")

type RunID = str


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


def local_arg() -> bool:
    parser = argparse.ArgumentParser()
    parser.add_argument("--local", choices=["true", "false"], default="false")
    return parser.parse_args().local == "true"


def github_run() -> RunID:
    """
    wait for GitHub's test run of HEAD, which also builds both apps; exit with its log if it failed;
    commits that change none of BUILD_PATHS start no run, so it is the run of the latest one that did
    """

    if git("status", "--porcelain", "--untracked-files=no"):
        raise SystemExit("ERROR: uncommitted changes never reach GitHub: commit and push them (git-commit with push), or pass local true")

    head = git("rev-parse", "HEAD")
    if not git("branch", "--remotes", "--contains", head):
        raise SystemExit(f"ERROR: {head[:7]} is not on GitHub: push it (git-push), or pass local true")

    commit = git("log", "-1", "--format=%H", "HEAD", "--", *BUILD_PATHS)

    run_id = find_run(commit)
    print(f"waiting for GitHub's run of {commit[:7]}: https://github.com/{REPOSITORY}/actions/runs/{run_id}", flush=True)
    watch_run(run_id)
    return run_id


def watch_run(run_id: RunID) -> None:
    watched = subprocess.run(["gh", "run", "watch", run_id, "--repo", REPOSITORY, "--exit-status", "--interval", "10"], stdout=subprocess.DEVNULL, check=False)
    if watched.returncode != 0:
        failed = subprocess.run(["gh", "run", "view", run_id, "--repo", REPOSITORY, "--log-failed"], capture_output=True, text=True, check=False)
        print("\n".join(failed.stdout.splitlines()[-60:]))
        raise SystemExit(f"ERROR: GitHub's run {run_id} failed; the end of its log is above")


def find_run(commit: str) -> RunID:
    # A run appears a few seconds after the push.
    for _ in range(24):
        listed = subprocess.run(
            ["gh", "run", "list", "--repo", REPOSITORY, "--workflow", WORKFLOW, "--commit", commit, "--event", "push", "--limit", "1", "--json", "databaseId", "--jq", ".[].databaseId"],
            capture_output=True, text=True, check=False,
        )
        if run_id := listed.stdout.strip():
            return run_id
        time.sleep(5)

    raise SystemExit(f"ERROR: no GitHub run of {commit[:7]} after two minutes; see https://github.com/{REPOSITORY}/actions")


def download_bundle(run_id: RunID, variant: Variant) -> Path:
    # The apps are kept for a week; after that, running the same run again
    # builds the same commit afresh (GitHub allows it for 30 days).
    if not artifact_kept(run_id, variant.name):
        print(f"{variant.name} from run {run_id} has expired; running it again", flush=True)
        if subprocess.run(["gh", "run", "rerun", run_id, "--repo", REPOSITORY], check=False).returncode != 0:
            raise SystemExit("ERROR: GitHub won't run it again (too old?): push a change to the app, or pass local true")
        time.sleep(10)
        watch_run(run_id)

    with tempfile.TemporaryDirectory() as folder:
        run("gh", "run", "download", run_id, "--repo", REPOSITORY, "--name", variant.name, "--dir", folder)
        shutil.rmtree(variant.bundle, ignore_errors=True)
        variant.bundle.parent.mkdir(exist_ok=True)
        run("ditto", "-x", "-k", f"{folder}/{variant.name}.zip", str(variant.bundle.parent))

    # Signed on GitHub with the same certificate, so it keeps the Accessibility permission.
    run("codesign", "--verify", "--strict", str(variant.bundle))
    print(f"downloaded {variant.bundle}")
    return variant.bundle


def artifact_kept(run_id: RunID, name: str) -> bool:
    listed = subprocess.run(
        ["gh", "api", f"repos/{REPOSITORY}/actions/runs/{run_id}/artifacts", "--jq", f'.artifacts[] | select(.name == "{name}" and (.expired | not)) | .id'],
        capture_output=True, text=True, check=False,
    )
    return bool(listed.stdout.strip())


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=microspace_root(), capture_output=True, text=True, check=True).stdout.strip()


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
