# fx-window-manager


A small macOS app that snaps a window when you drag it by its title bar and let go: in the menu bar for the full screen, on a small square in a corner for a quarter or in the middle of an edge for a half, or on the square at the middle of the screen for a window half the screen's size in the middle. An outline shows where it will go, and the window glides there. Unlike macOS's own tiling, it never puts the window back to its old size when you drag it out again.

- [docs/functional-design.md](docs/functional-design.md): what it does, as you see it
- [docs/technical-design.md](docs/technical-design.md): how it works
- [docs/ideas.md](docs/ideas.md): what may come next
- [docs/moving-to-github.md](docs/moving-to-github.md): how building, testing and releasing moved to GitHub, as a guide for other projects


## Install

Homebrew installs and updates it, from the [fjcp-au/homebrew-public](https://github.com/fjcp-au/homebrew-public) tap:

```sh
brew install --cask fjcp-au/public/fx-window-manager
brew upgrade --cask fx-window-manager   # to update
```

- **First launch:** allow it under System Settings → Privacy & Security → Accessibility
- **Not notarized:** the cask clears macOS's quarantine flag so it opens
- **Installing by the full name** taps `fjcp-au/public` and trusts the cask as it goes
- **Without Homebrew:** unzip `fx-window-manager-X.Y.Z.zip` from the [latest release](https://github.com/fjcp-au/fx-window-manager/releases/latest) into `/Applications`, then run `xattr -dr com.apple.quarantine /Applications/fx-window-manager.app`


## Release

GitHub Actions does the release, in `.github/workflows/release.yml`:

1. `gh workflow run release -f version=X.Y.Z` (or the "Run workflow" button on the repo's Actions tab): it bumps `Resources/Info.plist`, commits, tags `vX.Y.Z` and pushes; pushing a `vX.Y.Z` tag whose commit already has that version starts it too
2. It tests, builds, signs, zips, publishes the GitHub release and updates the cask in `fjcp-au/homebrew-public`
3. `brew update && brew upgrade --cask fx-window-manager`, to run it here

- **Its secrets:** the signing certificate as a base64 `.p12` and its password (`SIGNING_CERTIFICATE_P12`, `SIGNING_CERTIFICATE_PASSWORD`), and an SSH deploy key that may push to the tap alone (`TAP_DEPLOY_KEY`)
- **Tests** run on GitHub on every push that changes the app (not docs alone), in `.github/workflows/test.yml`, which then builds both apps and keeps them for a week
- **Same Xcode as the laptop:** both workflows pin Xcode 27.0; bump them when the laptop's Xcode changes


## Build and run

A Swift package with no dependencies, so `swift build` and `swift test` work on their own. SwiftPM can't make a `.app`, so `scripts/build-app.py` assembles, signs and checks it, for the release workflow and for the safe scripts in `.microspace/safe-scripts/`.

By default the scripts leave the work to GitHub, to keep the load off the laptop: they wait for the test run of the pushed commit and download its apps. With `local` true they build and test here, for working offline.

```sh
fx-build     # build/fx-window-manager.app, as a release builds it
fx-run       # build/fx-window-manager-dev.app, launched in place of the installed app
fx-test      # the library's unit tests
```

- **The development copy** has its own name, Accessibility permission and log; to go back, quit it and open `fx-window-manager`
- **Signing:** both are signed with a self-signed certificate named `fx-window-manager`; make it once with `scripts/make-signing-certificate.py`, and import the same one on every Mac that builds, and into the release workflow's secrets
- **First launch** of either: macOS asks for Accessibility access, and the app waits until it has it

The log is at `~/.local/state/fx-window-manager/fx-window-manager.txt` (the development copy's is `fx-window-manager-dev.txt` beside it), or under `$XDG_STATE_HOME`; click the Dock icon to open it.


## Layout of the source

| Path                                  | What                                                                           |
| ------------------------------------- | ------------------------------------------------------------------------------ |
| `Package.swift`                       | the library, the app, the icon writer and the tests                            |
| `Sources/fx-window-manager-core/`     | the zones, the target frames, the easing, coordinate conversion, the icon      |
| `Sources/fx-window-manager/`          | the app: start-up, menus, watching the drag, outline and marker, snapping, log |
| `Sources/fx-window-manager-icon/`     | writes `AppIcon.icns` into the bundle at build time                            |
| `Tests/fx-window-manager-core-tests/` | unit tests for the library                                                     |
| `Resources/Info.plist`                | the bundle's identity and version                                              |
| `scripts/`                            | the build script, and the one-off script that makes the signing certificate    |
| `.github/workflows/`                  | the tests on each push that changes the app, and the release                   |


## Licence

MIT, in [LICENSE](LICENSE).
