# Instructions for AI agents


## Documentation

- `$/README.md` is the introduction and stays short.
- `docs/functional-design.md` says what the app does; `docs/technical-design.md` says how. Update them in the same change as the code, not after.


## Building and testing

- `swift build` and `swift test` must run outside the sandbox: SwiftPM compiles its manifest inside its own `sandbox-exec`, which a nested sandbox refuses, and the compiler can't write its cache under `/var/folders`.
- Use the `fx-build`, `fx-run` and `fx-test` safe scripts, which run outside it. They share the `_fx.py` helper (files starting with `_` are helpers, never listed as tools); the bundle itself is built, signed and checked by `scripts/build-app.py`, which the release workflow runs too.
- **Build and test on GitHub, not here** (Felix, 2026-12-23: builds load the laptop, and he'd rather wait). Commit and push (`git-commit` with `push`), then `fx-test`, `fx-build` or `fx-run`: each waits for GitHub's test run of `HEAD` and downloads its apps. Pass `local` true only when offline or when Felix asks.
- GitHub's workflows pin the laptop's Xcode (`runs-on: xcode-27` and `DEVELOPER_DIR` in `test.yml` and `release.yml`). When `xcodebuild -version` here changes, move both to the same Xcode, from the runner's list in `github.com/actions/runner-images`.
- Each script needs front matter with both `description:` and `args:` (`args: []` when it takes none), or the loader skips it.
- The build signs with the self-signed `fx-window-manager` certificate, never ad hoc and never a personal certificate: macOS ties the Accessibility permission to the signature, an ad-hoc one changes on every build, and a personal one shows its owner's email to anyone who downloads the app.
- Homebrew owns `/Applications/fx-window-manager.app`: never copy a build there. `fx-run` tries a change as the separate `fx-window-manager-dev` app.
- Snapping itself can only be tested by hand: drag a window and read the log.


## Releasing

When Felix says "release" or "ship", the agent does all of it; GitHub Actions does the work, so this replaces the `ship` skill's tag, push, publish and install steps here (`publish-release` and `install-release` are not used).

1. **Check:** everything to ship is committed and pushed (`git status --short`, `git-fetch`), and the latest test run on GitHub for that commit passed (`gh run list --repo fjcp-au/fx-window-manager --workflow test.yml --limit 1`)
2. **Pick the version:** semver from `git describe --tags --abbrev=0` and `git log <tag>..HEAD --oneline`
3. **Start it:** `gh workflow run release --repo fjcp-au/fx-window-manager -f version=X.Y.Z`, as `run-shell` with `unsandboxed: true`; it bumps `Resources/Info.plist`, commits, tags, tests, builds, signs, publishes the release and updates the cask in `fjcp-au/homebrew-public`
4. **Watch it:** `gh run watch <id> --repo fjcp-au/fx-window-manager --exit-status` (the id from `gh run list --workflow release.yml --limit 1`); on a failure, `gh run view <id> --log-failed`, fix, push and start it again (a failed run that already pushed its tag needs the next patch version)
5. **Check it:** `gh release view vX.Y.Z` lists the zip and `SHA256SUMS`, and the tap's latest commit is "fx-window-manager X.Y.Z"
6. **Bring the bump here:** `git-fetch`, then `git-pull-ff`
7. **Install it here:** `brew update` and `brew upgrade --cask fx-window-manager`, unsandboxed; check `/Applications/fx-window-manager.app`'s version
8. **Tell Felix** it is ready to restart; he quits and opens it himself

- The tests also run on GitHub on every push that changes the app (code, tests, resources, scripts, the test workflow); a push that breaks them shows a red mark on the commit. Docs and notes start no run, so push them freely.
- The repo is public: no personal email, home folder path or private repo name in a commit, a file or the built app; commit as the GitHub no-reply address.
- The version lives in `Resources/Info.plist` alone (`CFBundleShortVersionString` and `CFBundleVersion`), bumped in the commit being tagged (the release workflow makes that commit when run by hand).
