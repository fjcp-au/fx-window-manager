#!/usr/bin/env python3
# ---
# description: "get the development bundle, build/fx-window-manager-dev.app (its own name, bundle ID and log), from GitHub's test run of HEAD (network; HEAD must be committed and pushed), or built here with local true; then stop the installed fx-window-manager and any running development copy, and launch the new one"
# args:
#   - name:        local
#     description: true to build on this Mac (offline, or when Felix asks); by default GitHub builds it
#     arg-type:    boolean
# when:        you need to try a change on the desktop
# timeout:     900
# stdout:      the run's link, then a line naming the running app and how to go back to the installed one
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import DEVELOPMENT, PRODUCTION, build_bundle, download_bundle, github_run, local_arg, run, stop_running


def main() -> int:
    bundle = build_bundle(DEVELOPMENT) if local_arg() else download_bundle(github_run(), DEVELOPMENT)

    # Two copies would both snap the same drag, so the installed one stops.
    stop_running(PRODUCTION)
    stop_running(DEVELOPMENT)

    run("open", str(bundle))
    print(f"running {bundle}; to go back, quit it and open {PRODUCTION.name} from /Applications")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
