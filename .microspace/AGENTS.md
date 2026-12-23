# Instructions for AI agents


## Documentation

- `$/README.md` is the introduction and stays short.
- `docs/functional-design.md` says what the app does; `docs/technical-design.md` says how. Update them in the same change as the code, not after.


## Building and testing

- `swift build` and `swift test` must run outside the sandbox: SwiftPM compiles its manifest inside its own `sandbox-exec`, which a nested sandbox refuses, and the compiler can't write its cache under `/var/folders`.
- Use the `fx-build`, `fx-run` and `fx-test` safe scripts, which run outside it. They share the `_fx.py` helper (files starting with `_` are helpers, never listed as tools); the bundle itself is built by `scripts/build-app.py`, which the release workflow runs too.
- Each script needs front matter with both `description:` and `args:` (`args: []` when it takes none), or the loader skips it.
- The build signs with the self-signed `fx-window-manager` certificate, never ad hoc and never a personal certificate: macOS ties the Accessibility permission to the signature, an ad-hoc one changes on every build, and a personal one shows its owner's email to anyone who downloads the app.
- Homebrew owns `/Applications/fx-window-manager.app`: never copy a build there. `fx-run` tries a change as the separate `fx-window-manager-dev` app.
- Snapping itself can only be tested by hand: drag a window and read the log.


## Releasing

- GitHub Actions does the release: `gh workflow run release -f version=X.Y.Z` (unsandboxed); the README's "Release" section has the steps, ending with `brew upgrade --cask fx-window-manager`. Watch it with `gh run watch`.
- The tests also run on GitHub on every push; a push that breaks them shows a red mark on the commit.
- The repo is public: no personal email, home folder path or private repo name in a commit, a file or the built app; commit as the GitHub no-reply address.
- The version lives in `Resources/Info.plist` alone (`CFBundleShortVersionString` and `CFBundleVersion`), bumped in the commit being tagged (the release workflow makes that commit when run by hand).
