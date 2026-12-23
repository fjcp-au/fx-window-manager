# fx-window-manager: technical design

How the app described in the [functional design](functional-design.md) is built.


## Principles

- Apple's frameworks only: Swift, AppKit and the Accessibility API, built with Xcode's command line tools. No third-party code or build tools.
- Small enough to read in one sitting.
- Everything that can be worked out without a screen is in a library with unit tests.
- Lowercase-with-dashes names everywhere: the app is `fx-window-manager.app`, its bundle ID `au.fjcp.fx-window-manager`.
- Homebrew installs and updates the app, on the author's own Macs too; the project folder only builds and tries it.


## Structure

A Swift package with no dependencies, so `swift build` and `swift test` work on their own:

| Part                           | Holds                                                                                                                                                                                                                                |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `fx-window-manager-core`       | the library: which zone a point is in, the centre marker, each zone's target frame, the easing of the move, the conversion between coordinate systems, the screen under the cursor, the log's path and line format, the icon drawing |
| `fx-window-manager`            | the app: start-up, the menus, watching the drag, the outline and the centre marker, moving the window, the log                                                                                                                       |
| `fx-window-manager-icon`       | a build-time tool that writes the app icon into the bundle                                                                                                                                                                           |
| `fx-window-manager-core-tests` | unit tests of the library                                                                                                                                                                                                            |
| `Resources/Info.plist`         | the bundle's settings, and the one place the version lives                                                                                                                                                                           |

SwiftPM can't make a `.app` bundle, so a build script assembles it around the app's binary. Swift turns the dashes in target names into underscores for module names.


## Watching the drag

- A global event monitor for left mouse down, dragged and up, and for modifier key changes, sees the mouse in every other app. It is listen-only, so it can't block or change input, and it needs no more than the Accessibility permission.
- **On mouse down,** the Accessibility API gives the element under the cursor and from it the window. The app records the window and its frame. Anything that isn't a standard window (by its Accessibility role and subrole), or is in full screen, is ignored. Calls to other apps time out after half a second, so a hung app can't hang this one.
- **While dragging,** the app reads the window's frame at most every 50 ms until it sees the window move without changing size: a title-bar drag. From then on it shows the centre marker and works out the zone under the cursor on each event, which needs no call to the other app; it makes no further call. A drag that moves no window, such as selecting text, costs one call every 50 ms.
- **On mouse up,** the app reads the window's frame again:
  - position changed, size unchanged: a drag by the title bar, so go on
  - size changed: a resize, so do nothing
  - neither: a click, so do nothing
- **Command** is read from the modifier flags while dragging and at mouse up. If either Command key is down, the outline and the marker go and nothing snaps.
- **The target** comes from the library, given the cursor position and the screen's frames. The menu bar zone is everything above the visible frame (the Dock is never at the top); with the menu bar hidden, it is 24 points. Below it are nine squares, each two menu bars wide and tall: one in each corner of the screen (a quarter), one in the middle of each edge (a half), and the centre marker. The edge squares line up with the centre marker, and the bottom ones reach the screen's lowest row of pixels.
- **The outline** is a borderless window above ordinary windows and the menu bar (so the menu bar's zone shows), on every Space, that clicks pass through. A layer draws a rounded frame, a white line inside a thin dark one, with a faint fill, so it shows on light and dark windows. It grows from the zone's square to the target as the cursor enters a zone (0.2 s), slides to the next target as the cursor moves between zones, and fades out (0.15 s) when the cursor leaves the zones, Command goes down or the mouse goes up.
- **Finding the window:** the app asks Accessibility for the element under the cursor and takes its window. If that fails (some apps, busy ones especially, answer the hit test with an error), it takes the topmost window at the cursor from the window server's list and finds the owning app's Accessibility window with the same frame, waiting up to 3 s for the app to answer.
- **The zone markers** are the same kind of window and drawing, one each for the menu bar and the nine squares, on the cursor's screen. The library's `zoneFrames` gives their frames, from the same list `area(at:)` uses. They fade in (0.15 s) together (0.15 s) once the drag is known to be a title-bar drag, follows the cursor to another screen, and fades out with Command or at mouse up.
- **The move** starts after a short delay (about 50 ms), so the window server has finished the drag first. The Accessibility API can only set a frame, so the app animates it: a timer sets the window's position and size about 60 times a second for 0.2 s, eased out (a cubic) and on whole points. Progress follows the clock, so a slow app skips steps rather than taking longer. The last step sets the target the careful way (below). A mouse down before the end puts the window at its target at once.


## Geometry

- **The screen** is the one holding the cursor. Its full frame defines the menu bar and the squares; its visible frame (without the menu bar and Dock) is the area the targets divide.
- **Auto-hiding Dock:** when Dock auto-hide is on, the area runs to the bottom of the screen even if macOS still reports space reserved for the Dock (it did once, until the Dock was restarted).
- **Halves and quarters** are whole points; on an odd width or height the right or top part gets the extra point. The centre target is half the width and half the height, rounded down, with the margins rounded down on the left and below.
- **Two coordinate systems:** AppKit measures from the bottom-left of the main screen, upwards; the Accessibility API measures from the top-left, downwards. All conversion happens in one library function, tested on more than one display layout. This is where homemade snappers usually go wrong.
- **Position, size, position:** at the end of the move, the app sets the position, then the size, then the position again, because some apps clamp a new size against the old position.
- **Checking the result:** after the move the app reads the frame back and logs it, with a note if it differs from the target.


## Permission

- At start-up the app checks for Accessibility permission and asks for it if missing.
- macOS ties the permission to the app's code signature. An ad-hoc signature changes on every build, which would lose the permission each time.
- So every build is signed with a self-signed certificate named `fx-window-manager`, in the login keychain. Its signature stays the same across builds and releases, and names no person.
- `scripts/make-signing-certificate.py` makes it, once. Every Mac that builds a release imports the same one (exported as a `.p12`), or each release would ask for the permission again.
- The app isn't notarized, so the cask clears the quarantine flag after installing.


## Log

- **Where:** `$XDG_STATE_HOME/fx-window-manager/<app name>.txt`, the app name being the bundle's (`fx-window-manager`, or `fx-window-manager-dev`), or under `~/.local/state` when `XDG_STATE_HOME` is unset, empty or relative (the XDG spec says to ignore a relative path). The folder and file are made if missing.
- **Environment:** an app started from the Dock or at login doesn't see a shell profile's variables, so `XDG_STATE_HOME` counts only if it is set for apps (`launchctl setenv`).
- **Format:** one line per event, in local time to the millisecond with the UTC offset, appended as written: `[2026-12-08 21:40:45.123+09:00] Safari: left half, 300,120 900x700 -> 0,33 756x879`.
- **Only the file:** no stdout (an app started from the Dock has no terminal) and no copy to macOS's unified log.


## Dock and menus

- The app runs with the regular activation policy, so it has a Dock icon and a menu bar, and no windows.
- A click on the Dock icon (the app delegate's reopen call) opens the log file with the default app for `.txt`.
- The Dock menu adds Open Log; macOS adds Options (with Open at Login) and Quit.
- The main menu has Open Log, Hide and Quit, since a regular app owns the menu bar while it is active.
- Quitting logs a shut-down line.
- Open at Login is macOS's own, so there is no LaunchAgent.


## Build, test and release

`scripts/build-app.py` builds either bundle, for the release workflow and for the safe scripts in `.microspace/safe-scripts/`, which run outside the sandbox (`swift build` needs that). Both bundles hold the same release binary, stripped of debug and local symbols (which name the build machine's folders), and are signed with the `fx-window-manager` certificate.

- **Checked after signing,** on the laptop and on GitHub alike: the signature verifies, its authority is the `fx-window-manager` certificate, and the binary names no home folder (`/Users/...`); any failure stops the build

- `fx-build`: the release bundle, `build/fx-window-manager.app`
- `fx-run`: the development bundle, `build/fx-window-manager-dev.app`; stop the installed app and any running development copy, and launch it
- `fx-test`: the library's unit tests
- **GitHub by default:** each script needs `HEAD` committed and pushed, waits for GitHub's test run of it, and downloads the bundle that run built (or prints the end of its log if it failed); when the bundle has expired after a week, it runs that run again first
- **`local` true:** the same work on the laptop, for working offline

The development bundle differs only in its `Info.plist`: name `fx-window-manager-dev`, bundle ID `au.fjcp.fx-window-manager.dev`. So macOS gives it its own Accessibility entry, and it writes its own log. Its menus take the name from the bundle.

GitHub Actions runs the tests on every push that changes the app, not on docs alone (`.github/workflows/test.yml`), then builds both bundles and keeps them as the run's artifacts for a week (not for a pull request, which gets no secrets), and does the release (`.github/workflows/release.yml`), on a GitHub-hosted Mac:

- **Toolchain:** the same Xcode as the author's Mac (27.0, build 27A266a, Swift 6.4), on the `xcode-27` runner with `DEVELOPER_DIR` set; when the Mac's Xcode moves on, both workflows move with it

- **Started** by hand with a version, when it bumps `Resources/Info.plist`, commits and tags `vX.Y.Z` itself, or by pushing such a tag
- **Signing:** both workflows import the certificate from the repo's secrets into a temporary keychain, and trust it for code signing there, as on the author's Macs (`.github/actions/import-signing-certificate/`)
- **Then** it tests, builds and checks the release bundle with `scripts/build-app.py`, zips it with `ditto`, publishes the GitHub release with `SHA256SUMS`, and sets the cask's version and sha256 in the public tap, `fjcp-au/homebrew-public`, pushing with a deploy key that may write to the tap alone
- `brew upgrade --cask fx-window-manager` then installs it


## Testing

- **Unit tests** cover the library: each square, the very corners, the menu bar, the squares' edges, the gaps between them, the centre marker, a hidden menu bar, the targets on a screen with the Dock at the bottom and at the side, the centre target on odd sizes, the easing, the coordinate conversion on single and multi-display layouts, the screen under the cursor, and the log's path and timestamp.
- **By hand:** dragging, resizing and Command-dragging real windows of a few apps, on one display and two, with the log open.


## Technical risks

- A managed Mac may refuse Accessibility permission to unapproved apps.
- Some apps refuse outside resizing or clamp to their own limits; the read-back after a move shows it in the log.
- Telling a title-bar drag from other drags relies on the frame before and after. A window that moves itself during a click (rare) could look like a drag.
- Another snapper running at the same time would act on the same drag.
- The animated move makes about a dozen Accessibility calls in a fifth of a second; an app slow to redraw as it resizes glides in jumps.
