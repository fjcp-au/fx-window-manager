# fx-window-manager


A small macOS app that snaps a window when you drag it by its title bar and let go: in the menu bar for the full screen, on a small square in a corner for a quarter or in the middle of an edge for a half, or on the square at the middle of the screen for a window half the screen's size in the middle. An outline shows where it will go, and the window glides there. Unlike macOS's own tiling, it never puts the window back to its old size when you drag it out again.

- [docs/functional-design.md](docs/functional-design.md): what it does, as you see it
- [docs/technical-design.md](docs/technical-design.md): how it works
- [docs/ideas.md](docs/ideas.md): what may come next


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

1. Bump the version in `Resources/Info.plist`, commit, tag `vX.Y.Z` and push
2. `fx-build`, then zip the bundle: `ditto -c -k --keepParent build/fx-window-manager.app tmp/release/X.Y.Z/fx-window-manager-X.Y.Z.zip`
3. `publish-release`, with `tap` set to a checkout of `fjcp-au/homebrew-public`: it publishes the zip on GitHub and updates the cask's version and checksum
4. `brew update && brew upgrade --cask fx-window-manager`, to run it here


## Build and run

A Swift package with no dependencies, so `swift build` and `swift test` work on their own. SwiftPM can't make a `.app`, so the safe scripts in `.microspace/safe-scripts/` assemble it:

```sh
fx-build     # build/fx-window-manager.app, the bundle a release zips
fx-run       # build/fx-window-manager-dev.app, launched in place of the installed app
fx-test      # the library's unit tests
```

- **The development copy** has its own name, Accessibility permission and log; to go back, quit it and open `fx-window-manager`
- **Signing:** both are signed with a self-signed certificate named `fx-window-manager`; make it once with `scripts/make-signing-certificate.py`, and import the same one on every Mac that builds a release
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
| `scripts/`                            | the one-off script that makes the signing certificate                          |
