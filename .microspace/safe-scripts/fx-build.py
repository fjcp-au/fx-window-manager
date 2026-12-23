#!/usr/bin/env python3
# ---
# description: "build the release bundle, build/fx-window-manager.app, with scripts/build-app.py (as the release workflow does): swift build, the bundle assembled, its binary stripped, its icon generated, and signed with the self-signed fx-window-manager certificate"
# args:        []
# when:        you need the app built, to check it compiles or to try a release build by hand
# timeout:     600
# stdout:      swift build's output, then a line naming the built bundle
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import PRODUCTION, build_bundle


def main() -> int:
    build_bundle(PRODUCTION)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
