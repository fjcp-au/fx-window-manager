# fx-window-manager: functional design

A minimal window snapper for macOS. You drag a window to an area of the screen and it snaps to fill that area. The difference from macOS tiling and most other snappers is that a snapped window keeps its size when you drag it away. It changes size only when you resize it or snap it again.

The [technical design](technical-design.md) says how it is built.


## Why

- macOS tiling (Sequoia and later) remembers a window's size from before it was tiled, and puts it back when the window is dragged out of the tile. Apple has said this is by design ([FB16862942](https://github.com/1024jp/AppleFeedback/issues/8)), and there is no setting to turn it off.
- Third-party snappers (BetterSnapTool, Rectangle, Loop) can do this, but they are other people's software with access to every window.
- Apple's tiling is turned off on the author's Mac (System Settings → Desktop & Dock → Windows), so this app has the drag to itself.


## Snapping

You snap a window by dragging it by its title bar and letting go. Where the cursor is when you let go decides where the window goes.

- **In the menu bar:** the window fills the screen, leaving the menu bar and the Dock showing.
- **In a corner square:** below the menu bar, each corner of the screen has a small square, two menu bars wide and tall. Letting go on it gives that corner's quarter.
- **In an edge square:** the middle of each edge has the same square, lined up with the centre one. Letting go on it gives that side's half: left, right, top or bottom.
- **On the centre square:** a square of the same size at the middle of the screen. Letting go on it puts the window in the middle of the screen, at half its width and half its height.
- **The zones are outlined too:** once a window is being dragged, the menu bar and the nine squares show in the same outline, so you can see where to drop. They fade out when you let go.
- **Anywhere else** does nothing, so a window can be moved around the screen as usual.
- **While you drag,** an outline shows where the window will go. It grows out of the zone's square as the cursor enters it, moves as the cursor goes from zone to zone, and fades when the cursor leaves the zones or you let go.
- **When you let go in a zone,** the window glides into place, growing or shrinking from where you let it go, in a fifth of a second.
- **Holding either Command key** turns snapping off for that drag, so a window can be put anywhere, the zones included. The outline and the squares go while Command is down.
- **With the menu bar hidden,** the menu bar zone is 24 points tall and the squares are 48 points.
- **Dragging a snapped window away** leaves its size alone. There is no restore to an earlier size.
- **Resizing a window** never snaps it, wherever the cursor ends up.
- **With more than one display,** the screen the cursor is on is the one that counts.

Halves, quarters, the centre and full screen are worked out from the screen's usable area: the part not covered by the menu bar or the Dock.

Only standard windows snap. Dialogs, sheets, panels and windows in their own full-screen Space are left alone.


## The app

It is an ordinary Mac app called `fx-window-manager`, with an icon in the Dock and no windows of its own.

- **Installing it:** with Homebrew (`brew install --cask fjcp-au/public/fx-window-manager`), which also updates it (`brew upgrade --cask fx-window-manager`).
- **Starting it:** open it like any other app. To start it at login, right-click its Dock icon and choose Options → Open at Login.
- **Clicking the Dock icon** opens its log file in the default text editor.
- **Right-clicking the Dock icon** offers Open Log, the Options submenu, and Quit.
- **While it is the active app,** its menu bar has Open Log, Hide and Quit (⌘Q).
- **First launch:** it needs Accessibility permission to move other apps' windows. If it doesn't have it, macOS asks, and the app logs that it is waiting. It is granted once, in System Settings → Privacy & Security → Accessibility.
- **It only watches the mouse.** It never blocks, delays or changes a click.


## The log

- A plain text file, `~/.local/state/fx-window-manager/fx-window-manager.txt`, or under `$XDG_STATE_HOME` when that is set for apps. The `.txt` ending makes it open in a text editor.
- The development copy (below) writes `fx-window-manager-dev.txt` beside it.
- Each line has a timestamp.
- It records start-up and shut-down, the permission check, and each snap: the app, the target (such as "left half"), and the window's frame before and after.
- It also records a snap that failed, and why (for example, an app that refused the new size).


## The development copy

- **A separate app:** a change being tried runs as `fx-window-manager-dev`, built in the project folder, never installed.
- **Its own name, permission and log,** so it never mixes with the installed app.
- **One at a time:** starting it quits the installed app, since both would snap the same drag; to go back, quit it and open `fx-window-manager`.


## Known limits

- **Accidental snaps:** letting go in a zone snaps the window. The outline shows it coming; hold Command to avoid it.
- **Stubborn apps:** some apps refuse to be resized from outside, or keep to their own minimum or maximum size. The window then lands as close as the app allows.
- **Slow apps:** a window that is slow to redraw as it changes size glides in jumps, though it still lands on time.
- **Work Macs:** a managed Mac may not allow Accessibility permission for apps the company hasn't approved.
- **Other snappers:** if BetterSnapTool or another snapper is running too, both will act on the same drag.


## Possible later

- Keyboard shortcuts for the same snaps.
- A way to pause it.
- A list of apps to leave alone.


## Not in scope

- Full screen in its own Space. That is left to macOS.
- Automatic tiling of every window, saved layouts, gestures.
