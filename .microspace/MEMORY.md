# Memory


- 2026-12-23: origin is `https://github.com/fjcp-au/fx-window-manager`, over HTTPS, public (fjcp-au is to become the public organisation, fjcp-dev holds the private repos), started afresh with one commit at v1.2.2 (the first build signed with the self-signed certificate).
- 2026-12-08: the package uses Swift 5 language mode, yet top-level code in `main.swift` needs `MainActor.assumeIsolated` to create the `@MainActor` app delegate.
- 2026-12-09: releasing (v1.0.0): `release-gate` is Rust-only, so `fx-test` is the gate; zip the app with `ditto -c -k --keepParent` unsandboxed (the sandbox denies ditto reading `build/`); `publish-release` with `tap` set to the checkout of the public tap `fjcp-au/homebrew-public` (`MEMORY.local.md` says where it is on each machine; the script finds a tap itself only above the microspace, so pass it). A no-op if the tap is already at the version. 2026-12-23: `publish-release` now refuses a release with no backlog item, so v1.2.2 went out with `gh release create` (zip and `SHA256SUMS`), and the cask's version and sha256 were set by hand.
- 2026-12-09: Homebrew 7 passes the request URL to `_curl_args`; the tap's download strategy now takes it (it broke every tap formula and cask). `brew` runs unsandboxed; the public tap needs no token.
- 2026-12-09: launching right after stopping the old copy can end with `_LSOpenURLsWithCompletionHandler() failed with error -600`, as it opens before the old one has quit; harmless. Felix quits and restarts the installed app himself: after a `brew upgrade`, tell him it is ready to restart.
