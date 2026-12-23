# Ideas


## To do


### Sign with Developer ID and notarize

The tests and the release already run on GitHub Actions, signed with the self-signed certificate. Sign with the author's Apple Developer ID instead, and notarize.

- [ ] **Make the Apple pieces** (by hand, in Xcode or on the developer site):
  - a **Developer ID Application** certificate; check what name and team ID it shows (`codesign -dvv`), and that it carries no email
  - an **App Store Connect API key** for notarizing (Users and Access → Integrations): the `.p8` file, its key ID and issuer ID
- [ ] **Swap the repo's secrets:** the Developer ID certificate as a `.p12` and its password, in place of the self-signed one; add the API key's `.p8`, key ID and issuer ID
- [ ] **The release workflow:**
  - sign with the Developer ID certificate, with the hardened runtime; drop the step that trusts the self-signed certificate
  - notarize (`xcrun notarytool submit --wait`) and staple the ticket (`xcrun stapler staple`) before zipping
- [ ] **`scripts/build-app.py`:** take the signing identity as an option; the test workflow signs the development copy with it too, so its Accessibility permission holds
- [ ] **The cask:** drop the `postflight_steps` that clears the quarantine flag, once releases are notarized
- [ ] **Switch over:** grant Accessibility once more for the Developer ID build; after that it holds across updates, as macOS ties it to the team ID
- [ ] **Retire the self-signed certificate:** remove `scripts/make-signing-certificate.py`, and the certificate from each Mac's keychain and from the repo's secrets
- [ ] **Docs:** the README's "Release" and "Build" sections, `docs/technical-design.md`'s "Permission" and "Build" sections, and `.microspace/AGENTS.md`

What stays on the laptop: writing code, testing snapping by hand with the development copy GitHub built, and `brew upgrade --cask fx-window-manager`.


### Test snapping on GitHub

Snapping is tested only by hand. GitHub's Mac runners have System Integrity Protection off, so a workflow can grant Accessibility without a click (by adding rows to `TCC.db`, as GitHub's own image setup does), and drive a real drag.

- [ ] **Grant Accessibility** on the runner to the development app and to the test driver (posting mouse events needs it too)
- [ ] **A test driver:** a small Swift program that opens a test window, posts a mouse drag of its title bar with `CGEvent` to each target (the menu bar, each corner, the middle of each edge, the middle square), lets go, then reads the window's frame through the Accessibility API
- [ ] **Check each result:** the frame matches the expected full screen, quarter, half or middle within a few points, after the glide ends; and the app's log names the same target
- [ ] **Run it in the test workflow,** after the build, against the development app it just built
- [ ] **Make it reliable:** wait on the frame rather than fixed sleeps; rerun once before calling it a failure; keep the runner's log and a screenshot on failure
- [ ] **Never on the laptop by default:** it would move windows on Felix's screen
- [ ] **Docs:** `docs/technical-design.md`'s "Testing" section, the README and `.microspace/AGENTS.md` (snapping no longer only by hand)

What it can't check: that the outline and the glide look right.
