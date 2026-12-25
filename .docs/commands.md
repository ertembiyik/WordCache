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
the image's default Xcode. A pull request into `main` that touches only the site, the store artwork, release records or docs can't affect
the app (`mise run repo:affects-app <base>` decides, and any other file means it can), so its gate checks the docs alone
on Linux.

The build goes through `.github/actions/build-and-test`. It restores DerivedData by a key that starts with the Xcode
build, then its install, then the Tuist manifests and `Package.resolved`, so one Xcode never builds on another's
products. Pushes to `main` save DerivedData; a pull request saves it only when it found none, so pull requests never
evict `main`'s. A fresh checkout gives every file a new inode and time, so `mise run ios:ci-reuse-build` (CI only)
stamps each file with a time derived from its content and has the build system ignore inode changes: only what
changed rebuilds. The build runs under `env -i`, since GitHub's per-run variables would otherwise reach every task as
build settings. `mise run ios:ci-test` (CI only)
then runs the scheme's test bundles against the simulator's runtime without booting it, since on the hosted image the
boot takes minutes and the tests seconds. A failed run keeps its output as the `test-logs-<job>` artifact.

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
platform with its previous live version. Test affected flows on each applicable platform
and document why unchanged areas need no additional run.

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

[WordCache](https://wordcache.app) runs on the `wordcache-site` Cloudflare Worker. Astro builds the home,
privacy and 404 pages in `site/dist`. The Cloudflare Vite plugin packages them with Hono and the bindings
in `site/cloudflare.config.ts`. Use Bun for the scripts and keep Node.js on PATH for `cf`.

```sh
cd site
bun install --frozen-lockfile
bun run dev      # build Astro once and run the Worker with local bindings
bun run check    # generate Worker types, check Astro and type-check the Worker and tests
bun test
bun run build    # build the pages and Worker into .cloudflare/output/v1
bun run preview  # serve that build locally, including the _headers rules
```

Use the local URL printed by the server. Worker edits reload during development. Restart for changes to
Astro pages. Local KV lives under `.cloudflare/state`. No Cloudflare account or production namespace is
needed for development. For local links, use the returned ID with the local server instead of the production
URL in the response.

`POST /api/packs` accepts a version 1 JSON pack up to 256 KiB and returns its ID, URL and delete token.
Anyone with the link can read the page at `/p/<id>` or download `/p/<id>.json`. Keep the token for
`DELETE /api/packs/<id>` with `Authorization: Bearer <token>`. KV stores the validated pack, creation
time and token digest under the ID. Changes may take time to propagate across locations, and clients
can cache JSON for five minutes. `/.well-known/apple-app-site-association` links both app builds to `/p/*`.

### Deploy the website

From `site/`, sign in to the WordCache Cloudflare account and create the namespace **once per account**.

```sh
bun run cf login
bun run cf kv namespaces create --title wordcache-packs
```

Save the returned `id` in the deploying checkout's ignored `.env.local`. Reuse that ID for future deploys
and set the same environment variable in CI. The `PACK_CREATES` binding in `cloudflare.config.ts` sets
10 attempts per IP per minute per Cloudflare location. It reserves rate-limit namespace `73101` by
configuration alone. No separate rule or command is needed. Avoid reusing that number for other limits.

```sh
printf 'PACKS_KV_ID=%s\n' '<returned-id>' >> .env.local
set -a; source .env.local; set +a
bun run deploy
```

The deploy script rebuilds, then runs `cf deploy --prebuilt` for `wordcache.app`. Passing `dist` to
`cf deploy` would omit the Worker. To check the package locally, run `bun run build` and
`bun run cf deploy --prebuilt --dry-run`.

The screenshots in `site/src/assets/screens` are simulator captures with `-seedSampleWords`. The phone
bezel is Apple's (`site/src/assets/apple/NOTE.md`).
