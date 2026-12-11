# Running WordCache locally

You need a Mac with Xcode 27 and [mise](https://mise.jdx.dev). There's no backend and no account: the app runs
entirely on the device. No Apple Developer account is needed for the simulator.

```sh
git clone https://github.com/ertembiyik/WordCache.git
cd WordCache
mise install                      # Tuist, SwiftFormat, SwiftLint, pre-commit, swift-package-list
tuist install && tuist generate --no-open
mise run ios:run                  # builds, installs and launches on the booted simulator
```

`ios:run` uses the booted simulator, or boots an iPhone on Xcode's own iOS runtime when none is; with several booted,
pick one with `SIMULATOR=<udid>`. Or open `WordCache.xcworkspace` and run the `WordCache` scheme.

## On your Mac

```sh
mise run mac:run                  # builds the Mac app, signs it to run locally and opens it
```

The same app target builds a native Mac app. `mac:run` needs no Apple Developer account; the app it opens doesn't
sync with iCloud, which needs a provisioning profile. Its MCP server (Settings → MCP Server) lets AI apps on the
same Mac use your words: it is off until you turn it on, and the pane shows its address and the command that adds it
to Claude Code.

## On your own iPhone

Create `xcconfigs/Local.xcconfig` (it's git-ignored) with your team and a bundle id of your own. The app's iCloud
sync and push entitlements need a paid Apple Developer Program team; Xcode's automatic signing then creates the
iCloud container `iCloud.<your bundle id>` for you:

```
DEVELOPMENT_TEAM = ABCDE12345
BUNDLE_ID = com.example.wordcache
```

## What needs a real device

Some things don't work, or don't work fully, in the simulator:

- **Saying a word.** Dictation needs a microphone and Apple's on-device speech model for the language, which iOS
  downloads the first time. The simulator often can't download or run it.
- **Translation and pronunciation models.** Apple's translation languages and voices download on demand; the
  simulator may not have them.
- **iCloud sync.** It needs a device (or a simulator signed in to iCloud) and a build signed with the iCloud
  container. Without one the app runs as before, on the local database only.
- **Reminders.** Local notifications are scheduled in the simulator, but to see one arrive at the right time and open
  the app, use a device.

Every command, the tests and the checks are in [.docs/commands.md](.docs/commands.md).
