# Ideas


## To do


### Release from GitHub Actions, signed with Developer ID and notarized

Move testing and releasing off the laptop, and sign with the author's Apple Developer ID instead of the self-signed certificate.

- [ ] **Make the Apple pieces** (by hand, in Xcode or on the developer site):
  - a **Developer ID Application** certificate; check what name and team ID it shows (`codesign -dvv`), and that it carries no email
  - an **App Store Connect API key** for notarizing (Users and Access → Integrations): the `.p8` file, its key ID and issuer ID
- [ ] **Add the repo's secrets:**
  - the Developer ID certificate as a `.p12`, and its password
  - the API key's `.p8`, key ID and issuer ID
  - a fine-grained token that can push to `fjcp-au/homebrew-public` alone
- [ ] **A test workflow:** `swift test` on a GitHub-hosted Mac on every push
- [ ] **A release workflow,** run by a `vX.Y.Z` tag or by hand with a version (`gh workflow run release -f version=X.Y.Z`):
  - bump the version in `Resources/Info.plist`, commit and tag (when run by hand)
  - test, build, assemble, strip and make the icon
  - sign with the Developer ID certificate, from a temporary keychain, with the hardened runtime
  - notarize (`xcrun notarytool submit --wait`) and staple the ticket (`xcrun stapler staple`)
  - zip with `ditto -c -k --keepParent`, write `SHA256SUMS`, publish the GitHub release
  - set the cask's version and sha256 in `fjcp-au/homebrew-public`, and push
- [ ] **A tap workflow** in `fjcp-au/homebrew-public`: `brew style` and `brew audit` on each change to a cask
- [ ] **The build scripts:** `fx-run` signs the development copy with the Apple Development certificate, which never leaves the laptop; `fx-build` stays for trying a release build by hand
- [ ] **The cask:** drop the `postflight_steps` that clears the quarantine flag, once releases are notarized
- [ ] **Switch over:** grant Accessibility once more for the Developer ID build; after that it holds across updates, as macOS ties it to the team ID
- [ ] **Retire the self-signed certificate:** remove `scripts/make-signing-certificate.py`, and the certificate from each Mac's keychain
- [ ] **Docs:** the README's "Release" and "Build" sections, `docs/technical-design.md`'s "Permission" and "Build" sections, and `.microspace/AGENTS.md`

What stays on the laptop: writing code, `fx-run` and testing snapping by hand, and `brew upgrade --cask fx-window-manager`.
