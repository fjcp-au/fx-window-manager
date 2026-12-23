#!/usr/bin/env python3
# ---
# description: "get the release bundle, build/fx-window-manager.app, built, signed and checked by scripts/build-app.py on GitHub (network): waits for the test run of HEAD, which must be committed and pushed, and downloads its app; with local true, builds it here instead"
# args:
#   - name:        local
#     description: true to build on this Mac (offline, or when Felix asks); by default GitHub builds it
#     arg-type:    boolean
# when:        you need the release app built, to try it by hand
# timeout:     900
# stdout:      the run's link, then a line naming the bundle
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import PRODUCTION, build_bundle, download_bundle, github_run, local_arg


def main() -> int:
    if local_arg():
        build_bundle(PRODUCTION)
    else:
        download_bundle(github_run(), PRODUCTION)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
