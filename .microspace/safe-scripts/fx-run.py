#!/usr/bin/env python3
# ---
# description: "build the development bundle, build/fx-window-manager-dev.app (its own name, bundle ID and log), stop the installed fx-window-manager and any running development copy, and launch the new one"
# args:        []
# when:        you need to try a change on the desktop
# timeout:     600
# stdout:      swift build's output, then a line naming the running app and how to go back to the installed one
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import DEVELOPMENT, PRODUCTION, build_bundle, run, stop_running


def main() -> int:
    bundle = build_bundle(DEVELOPMENT)

    # Two copies would both snap the same drag, so the installed one stops.
    stop_running(PRODUCTION)
    stop_running(DEVELOPMENT)

    run("open", str(bundle))
    print(f"running {bundle}; to go back, quit it and open {PRODUCTION.name} from /Applications")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
