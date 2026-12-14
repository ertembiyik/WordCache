# Commands

Tool versions are pinned in `.mise.toml`; run commands through `mise`. `mise tasks` lists every task.

## Setup

```sh
mise install                  # tuist, swiftformat, swiftlint, pre-commit, swift-package-list
pre-commit install            # format, lint, translations and docs checks on commit
tuist install                 # resolve Swift packages
tuist generate --no-open      # WordCache.xcworkspace
```

A contributor's own signing team and bundle id go in `xcconfigs/Local.xcconfig` (git-ignored; see
[RUNNING.md](../RUNNING.md)).

## Build, run and test

```sh
mise run ios:run -- <launch arguments>     # build Debug, install and launch on the booted simulator
mise run mac:run -- <launch arguments>     # build Debug for this Mac, sign it to run locally and open it
mise run ios:test                          # the WordCache scheme's tests on a simulator
mise run ios:test -- -only-testing:LearningKitTests
```

`mise run ios:install-device` builds Debug and installs it on the one connected iPhone (`DEVICE=<udid>` picks one), signed with an installed development profile of the configured team for the dev bundle id that carries its iCloud container and push (`PROFILE=<path>` picks one). It adds associated domains only if the profile includes that entitlement. It installs the iPhone app without its Watch app, whose two targets need profiles of their own. `-seedSampleWords` (Debug only) fills an empty database with German words at every stage, on iPhone and on Apple Watch.

`mac:run` builds the same app target for macOS without signing, then signs the app alone, ad hoc, with
`WordCache/Mac.entitlements` less iCloud, associated domains and push (those need a provisioning profile), so it runs sandboxed and
unsynced on any Mac with no Apple Developer account. A build-wide signing override would sandbox the Swift macro
plugins too and break them. For a Mac build that syncs, run the `WordCache` scheme on My Mac from Xcode with a team
that has a Mac development profile for the bundle id with iCloud and push. The Mac app keeps its database in its
sandbox container (`~/Library/Containers/<bundle id>`).

`ios:run` uses the booted simulator (`SIMULATOR=<udid>` when several are booted) and boots one when none is.
`ios:test` and CI pick their simulator with `mise run -q ios:simulator-id`: an iPhone on the selected Xcode's iOS
runtime. The `WordCache` scheme tests `WordModelKitTests`, `DueForecastKitTests`, `LearningKitTests`, `ExamplesKitTests`, `SpeechKitTests`,
`RemindersKitTests`, `StatsKitTests`, `WordsKitTests` and `MCPServerKitTests` (Swift Testing), in English (UK) whatever the simulator's language (`testActionOptions` in
`Tuist/ProjectDescriptionHelpers/Settings.swift`).

The same with plain `xcodebuild`:

```sh
xcodebuild -workspace WordCache.xcworkspace -scheme WordCache \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The Apple Watch app is the `WordCacheWatch` scheme; the `WordCache` scheme builds it too, since the iPhone app embeds
it. It needs the watchOS simulator runtime to run (`xcodebuild -downloadPlatform watchOS -buildVersion <version>`):

```sh
xcodebuild -workspace WordCache.xcworkspace -scheme WordCacheWatch \
  -destination 'generic/platform=watchOS Simulator' build
```

## Checks

| Command | What it checks |
|---|---|
| `mise run ios:format` | SwiftFormat (`-- --lint` to check only, or Swift files to limit) |
| `mise run ios:lint` | The custom SwiftLint rules; first proves every rule still fires on its inline fixtures |
| `mise run ios:check-translations` | Every language in `appLanguages` has every English string, with the same format specifiers and plural variables |
| `mise run repo:verify-docs` | Doc module names, `CLAUDE.md` symlinks to `AGENTS.md`, and the root `AGENTS.md` index of every module in `Workspace.swift` |

## CI

**iOS Gate** (`.github/workflows/ios.yml`) is the check `main` requires: the checks above, then a build and every
test of the `WordCache` scheme on a simulator. It runs on GitHub's hosted Xcode 27 image (`runs-on: xcode-27`) with
the image's default Xcode.

The build goes through `.github/actions/build-and-test`. It restores DerivedData by a key that starts with the Xcode
build, then its install, then the Tuist manifests and `Package.resolved`, so one Xcode never builds on another's
products. Pushes to `main` save DerivedData; a pull request saves it only when it found none, so pull requests never
evict `main`'s. A fresh checkout gives every file a new inode and time, so `mise run ios:ci-reuse-build` (CI only)
stamps each file with a time derived from its content and has the build system ignore inode changes: only what
changed rebuilds. The build runs under `env -i`, since GitHub's per-run variables would otherwise reach every task as
build settings. A failed run keeps its test results as the `test-results-<job>` artifact.

## Acknowledgements

The Settings app shows every Swift package's licence (Settings → Apps → WordCache → Acknowledgements) from
`WordCache/Resources/Settings.bundle`, which is generated and committed, in the app's languages. After adding,
removing or updating a package (`tuist install` first):

```sh
mise run ios:licenses
```

Licences for anything that isn't a Swift package go in `WordCache/Acknowledgements.json` (swift-package-list's
custom packages format); the task picks it up when it exists.

## Releases: a tag is a version

Before tagging, complete the [release checklist](releases/checklist.md) for the candidate,
commit the versioned record, and run `mise run repo:check-release X.Y.Z`. The release task
checks the record before signing. Run the same check before direct uploads and submissions,
including Mac releases. It checks completion only. Inspect the evidence and compare each
platform with its previous live version before marking rows complete.

```sh
git tag v1.0.0 && git push origin v1.0.0   # Actions → release archives that commit and uploads it
mise run ios:release                       # the same from the Mac, with the tag checked out
```

A tag `vX.Y.Z` is the version people see (`MARKETING_VERSION`); the build number is the upload's UTC time
(`YYYYMMDD.HHMM`), so every upload is newer than the last, and each tag identifies one commit. If a platform needs a later patch for the same store version, record its exact revision and build separately in the release record. `ios:release`
archives Release (`com.ertembiyik.WordCache`), exports for the App Store and uploads straight to App Store Connect
(`destination: upload`), where the build shows in TestFlight once Apple has processed it; submitting for review is a
step in App Store Connect. Other builds keep `1.0 (1)` from `xcconfigs/Common.xcconfig`.

On the Mac it needs a clean tree, the tag pushed, and an App Store Connect API key (App Store Connect → Users and
Access → Integrations, role App Manager or higher): `ASC_KEY_ID` and `ASC_ISSUER_ID` in the environment or in
`.env.release` (git-ignored), and the key file at `~/private_keys/AuthKey_<ASC_KEY_ID>.p8` or `ASC_PRIVATE_KEY_PATH`.

**Secrets in CI.** The release job runs in the `release` environment, which holds:

| Secret | What |
|---|---|
| `ASC_KEY_ID` | The App Store Connect API key's id |
| `ASC_ISSUER_ID` | The App Store Connect issuer id |
| `ASC_PRIVATE_KEY` | The key's `.p8` file, its full text |
| `CI_SIGNING_P12` | A base64 `.p12` of an Apple Development certificate and its key, for team MD55Y22MQS |
| `CI_SIGNING_P12_PASSWORD` | That `.p12`'s password |

The repository itself holds no secrets.

**Signing in CI.** Archives sign with Apple Development and exports re-sign with Apple's cloud-managed distribution
certificate through the App Store Connect key, so no distribution `.p12` exists. A fresh runner has no development
identity and would mint one per run (Apple caps them), so `mise run ios:ci-keychain` imports a fixed one from the
`CI_SIGNING_*` secrets into a temporary keychain. Create it once (for example `asc certificates create
--certificate-type DEVELOPMENT --generate-csr …`, then a `.p12` with `/usr/bin/openssl`, whose format `security
import` reads), and replace both secrets before it expires.

## Website

`site/` is [wordcache.app](https://wordcache.app): one static Astro page served as Cloudflare Workers assets
(`site/cloudflare.config.ts`, custom domain `wordcache.app` in the WordCache Cloudflare account). The screenshots in
`site/src/assets/screens` are simulator captures with `-seedSampleWords`; the phone bezel is Apple's
(`site/src/assets/apple/NOTE.md`).

```sh
cd site
bun install
bun run dev      # local server
bun run check    # astro check
bun run deploy   # build, then cf deploy to wordcache.app
```
