#!/usr/bin/env python3
# ---
# description: "run the library's unit tests (swift test), outside the sandbox, which SwiftPM needs"
# args:        []
# when:        you changed the library or its tests
# timeout:     600
# stdout:      swift test's own output
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import run


def main() -> int:
    run("swift", "test")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
