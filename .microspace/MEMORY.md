# Memory


- 2026-12-23: origin is `https://github.com/fjcp-au/fx-window-manager`, over HTTPS, public (fjcp-au is to become the public organisation, fjcp-dev holds the private repos), started afresh with one commit at v1.2.2 (the first build signed with the self-signed certificate).
- 2026-12-23: the GitHub repo and the tap `fjcp-au/homebrew-public` are locked down (Felix's word; the tap has the main ruleset only): issues, wiki and projects off, pull requests by collaborators only, and rulesets forbid deleting or force-pushing main and deleting or moving `v*` tags (no bypass, admins included). Undo with `gh api repos/fjcp-au/fx-window-manager/rulesets` and the repo's settings.
- 2026-12-08: the package uses Swift 5 language mode, yet top-level code in `main.swift` needs `MainActor.assumeIsolated` to create the `@MainActor` app delegate.
- 2026-12-23: v1.2.3 was the first release made by the GitHub workflow; v1.2.2 was the last made on the laptop. The signing certificate lives only in this Mac's login keychain and the repo's secrets (no `.p12` kept): if it is lost, make a new one with `scripts/make-signing-certificate.py`, replace the two secrets, and grant Accessibility once more.
- 2026-12-23: setup-uv publishes only full version tags (`@v10.4.2`, not `@v10`); a workflow naming a major tag fails at "Set up job". The fjcp-au organisation had deploy keys switched off; they are now on, for the tap's deploy key.
- 2026-12-09: launching right after stopping the old copy can end with `_LSOpenURLsWithCompletionHandler() failed with error -600`, as it opens before the old one has quit; harmless. Felix quits and restarts the installed app himself: after a `brew upgrade`, tell him it is ready to restart.
