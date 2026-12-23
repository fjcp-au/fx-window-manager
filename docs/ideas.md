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
- [ ] **`scripts/build-app.py`:** take the signing identity as an option; `fx-run` signs the development copy with the Apple Development certificate, which never leaves the laptop
- [ ] **The cask:** drop the `postflight_steps` that clears the quarantine flag, once releases are notarized
- [ ] **Switch over:** grant Accessibility once more for the Developer ID build; after that it holds across updates, as macOS ties it to the team ID
- [ ] **Retire the self-signed certificate:** remove `scripts/make-signing-certificate.py`, and the certificate from each Mac's keychain and from the repo's secrets
- [ ] **Docs:** the README's "Release" and "Build" sections, `docs/technical-design.md`'s "Permission" and "Build" sections, and `.microspace/AGENTS.md`

What stays on the laptop: writing code, `fx-run` and testing snapping by hand, and `brew upgrade --cask fx-window-manager`.
