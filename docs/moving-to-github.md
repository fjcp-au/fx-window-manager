# Moving builds, tests and releases to GitHub

How fx-window-manager went from building, testing and releasing on the laptop to doing all of it on GitHub Actions, on 2026-12-23, and what another project needs to do the same.


## Why

- **Load:** builds and test runs load the laptop, and many agents run them; GitHub's machines take that load, at the cost of a minute or two of waiting
- **Releases without the laptop:** a release is one command, and needs nothing installed or unlocked here
- **One way to build:** the laptop and GitHub run the same build script, so they can't drift apart


## Where it ended up

- **Every push that changes the app, on any branch:** GitHub runs the tests, then builds both apps (the release app and the development copy), signs and checks them, and keeps them for a week
- **The agents' `fx-test`, `fx-build` and `fx-run`:** wait for that run and download its apps, so nothing builds here; `local` true builds here, for working offline
- **A release:** `gh workflow run release -f version=X.Y.Z` bumps the version, commits, tags, tests, builds, signs, publishes the GitHub release and updates the Homebrew cask; then `brew upgrade` here
- **Timings:** a test run takes about a minute on GitHub (11 s from scratch on the laptop, 2 s after a small change); building both apps adds about 20 s; a release takes about a minute and a half


## The steps


### 1. Make the repo fit to be public

GitHub's standard runners are free for public repos; a private repo spends the account's minutes, and Mac minutes cost the most.

- **Review for private information:** emails, home folder paths, private repo names, real places and times in examples and tests, personal signing certificates (they show their owner's email)
- **Start the history afresh** when old commits carry private information: a new `.git`, one root commit, the old history kept in a private repo (here `fjcp-dev/fx-window-manager-old`)
- **Commit as the GitHub no-reply address,** set in the repo's own git config
- **Add a licence:** without one, a public repo is all rights reserved; this one and the tap are MIT, in `LICENSE`
- **Keep the agents' conversations out:** `.gitignore` takes `**/*.agent/*` but not `**/*.agent/agent.json`
- **Organisations:** public repos in `fjcp-au`, private ones in `fjcp-dev`


### 2. One build script, run by both

- **The script:** `scripts/build-app.py` (a `uv` script) builds, assembles, strips, signs and checks the bundle; the agents' scripts and both workflows call it, never their own copy of the steps
- **Checks inside the script,** not in the workflow, so the laptop runs them too: the signature verifies, it names the right certificate, and the binary holds no `/Users/` path
- **Offline:** builds and tests need no network, so `local` true still works on a plane


### 3. Pin GitHub to the laptop's toolchain

- **Find the laptop's:** `xcodebuild -version` and `swift --version`
- **Find a runner that has it:** the readmes of [actions/runner-images](https://github.com/actions/runner-images) list each image's Xcodes and their paths; here, the `xcode-27` runner has Xcode 27.0 (27A266a), though its default is 27.1
- **Select it:** `runs-on: xcode-27`, and `DEVELOPER_DIR: /Applications/Xcode_27.0.app/Contents/Developer` in the job's environment
- **Check it:** the run prints `swift --version`; it matched the laptop's exactly
- **Keep it so:** when the laptop's Xcode changes, move every workflow with it (written in `.microspace/AGENTS.md`)


### 4. Sign on GitHub

macOS ties the Accessibility permission to the signature, so GitHub must sign with the same certificate as the laptop.

- **The certificate:** self-signed, named `fx-window-manager` alone, so it names no person
- **Export it once** from the login keychain as a `.p12` with a password, put both in the repo's secrets (`SIGNING_CERTIFICATE_P12` as base64, `SIGNING_CERTIFICATE_PASSWORD`), then delete the `.p12` and the password: the keychain and the secrets are the only copies
- **On the runner:** `.github/actions/import-signing-certificate/` imports it into a temporary keychain and trusts it for code signing (`find-identity -v` lists only trusted identities); each workflow deletes the keychain at the end, even after a failure
- **Check it matches:** `codesign -d -r-` on a GitHub build shows the same designated requirement as a laptop build, so the permission carries over
- **Later:** a Developer ID certificate and notarisation, in `docs/ideas.md`


### 5. The test workflow

`.github/workflows/test.yml`:

- **Runs on** every push to any branch and every pull request that changes the app, and by hand
- **Not for docs alone:** `paths` lists what can change the app (code, tests, package, resources, build scripts, the workflow itself); a push of docs or notes starts no run, and the agents' scripts then wait for the run of the latest commit that did change the app (`BUILD_PATHS` in `_fx.py`, kept the same as the workflow's list)
- **Steps:** check out, print the Swift version, `swift test`; then, except for a pull request (a fork's gets no secrets), import the certificate, build both apps with the build script, zip them with `ditto` and upload them as artifacts kept for a week
- **Zipped first:** an artifact loses the executable bit and links, so each app goes up as a `ditto` zip


### 6. The release workflow

`.github/workflows/release.yml`:

- **Started by hand** with a version: it refuses a bad or existing version, bumps `Resources/Info.plist`, commits as `github-actions[bot]`, tags and pushes; or started by pushing a tag whose commit has that version
- **Then:** tests, imports the certificate, builds and checks with the build script, zips, writes `SHA256SUMS`, publishes the GitHub release
- **Then the cask:** checks out the tap with a deploy key that may push to the tap alone (`TAP_DEPLOY_KEY`), sets the version and sha256, commits and pushes
- **Proved** by a real release, v1.2.3, before anything was switched over


### 7. A public Homebrew tap

- **The tap:** `fjcp-au/homebrew-public`; installing by full name (`brew install --cask fjcp-au/public/fx-window-manager`) taps and trusts it in one step
- **Its own check:** a workflow runs `brew style` and `brew audit` on every push
- **The old cask** was removed from the private tap, whose README points to the public one


### 8. Make the local scripts use GitHub

`.microspace/safe-scripts/_fx.py`, behind `fx-test`, `fx-build` and `fx-run`:

- **Refuses** uncommitted or unpushed work, which GitHub can't see
- **Finds** the test run of the latest commit that changed the app (`HEAD`, unless only docs or notes came after it), waiting the few seconds a run takes to appear after a push, and watches it; on a failure, prints the end of its log
- **Downloads** the app the run built, unzips it into `build/` and verifies its signature; `fx-run` then launches it as before
- **`local` true** does it all here instead
- **The agents' instructions** say to build and test on GitHub, and to build here only offline or when Felix asks
- **Expired apps:** the built apps are kept for a week; when they have expired, the script runs the same run again (`gh run rerun`), which builds the same commit afresh, and downloads from that; GitHub allows a rerun for 30 days, after which the script says to push a change to the app or build here with `local` true


### 9. Lock the repos down

On both the app's repo and the tap:

- **Off:** issues, the wiki and projects
- **Pull requests:** by collaborators only (`pull_request_creation_policy=collaborators_only`)
- **Rulesets, with no bypass:** main can't be deleted or force-pushed; in the app's repo, `v*` tags can't be deleted or moved; normal pushes, the bot's included, still work
- **Not archived:** that would stop releases too


### 10. Write it down

- **README:** install, release, build and run
- **`docs/technical-design.md`:** the build, the workflows, the signing
- **`.microspace/AGENTS.md`:** how agents build, test and release, step by step
- **`.microspace/MEMORY.md`:** the facts worth keeping (where the certificate lives, the lock-down, the gotchas below)


## Gotchas met on the way

- **`astral-sh/setup-uv`** publishes only full version tags: `@v10.4.2` works, `@v10` fails at "Set up job"
- **Deploy keys** were switched off for the `fjcp-au` organisation; `gh api -X PATCH orgs/fjcp-au -F deploy_keys_enabled_for_repositories=true` turned them on
- **A fresh machine's tap** must be trusted before `brew audit` will load it: `brew trust fjcp-au/public`
- **openssl** reads a macOS-exported `.p12` only with `-legacy`
- **`gh run list --commit`** needs the full commit hash, not a short one
- **Every push started a run** at first, docs included; a `paths` list on the workflow's triggers fixed that, and the scripts had to learn to look past docs-only commits
- **An artifact loses the executable bit,** so the apps go up as `ditto` zips
- **The runner's default Xcode** is not always the one wanted: select it by path
- **The MICA sandbox** won't write to `.github/`, `scripts/` or `.microspace/safe-scripts/`: those writes need `unsandboxed`


## Checklist for another project

- [ ] Repo fit to be public, or the cost of private Mac minutes accepted
- [ ] A `LICENSE` file
- [ ] One build script that both the laptop and GitHub run, with its checks inside it
- [ ] The laptop's toolchain found and pinned in every workflow
- [ ] Signing secrets in the repo (if the project signs), and the local exports deleted
- [ ] A test workflow on every push that changes the app, uploading what it builds
- [ ] A release workflow, proved by one real release
- [ ] The agents' build and test scripts waiting for GitHub, with a `local` way out
- [ ] Issues, wiki, projects and outside pull requests off; main and tags protected
- [ ] README, design docs and agents' instructions updated
