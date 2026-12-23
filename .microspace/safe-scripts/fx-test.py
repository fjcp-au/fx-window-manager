#!/usr/bin/env python3
# ---
# description: "run the library's unit tests on GitHub (network): waits for the test run of HEAD, which must be committed and pushed, and prints the end of its log if it failed; with local true, runs swift test here instead, outside the sandbox, which SwiftPM needs"
# args:
#   - name:        local
#     description: true to run the tests on this Mac (offline, or when Felix asks); by default GitHub runs them
#     arg-type:    boolean
# when:        you changed the library or its tests, and pushed the commit
# timeout:     900
# stdout:      the run's link, then nothing more if it passed; or swift test's own output, run here
# ---

import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from _fx import github_run, local_arg, run


def main() -> int:
    if local_arg():
        run("swift", "test")
    else:
        github_run()
        print("the tests passed on GitHub")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
