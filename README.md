<p align="center">
  <img src=".github/assets/hero.jpg" width="960" alt="Look it up once. Keep it for good. WordCache's word list on an iPhone, sorted into new, learning and mastered, with word cards in German, French, Japanese and Spanish around it.">
</p>

<h1 align="center">WordCache</h1>

<p align="center">
  Look up a word once, keep it for good: an offline vocabulary app for iPhone, iPad, Mac and Apple Watch.
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6845969538">
    <img src=".github/assets/app-store-badge.svg" height="48" alt="Download on the App Store" />
  </a>
</p>

<p align="center">
  <a href="RUNNING.md">
    <img src=".github/assets/chips/platforms.svg" alt="For iPhone, iPad, Mac and Apple Watch" />
  </a>
  <a href="https://github.com/ertembiyik/WordCache/actions/workflows/ios.yml">
    <img src="https://github.com/ertembiyik/WordCache/actions/workflows/ios.yml/badge.svg?branch=main" alt="CI status" />
  </a>
  <a href="LICENSE">
    <img src=".github/assets/chips/license.svg" alt="Apache License 2.0" />
  </a>
</p>

<p align="center">
  <a href="https://wordcache.app">wordcache.app</a> ·
  <a href="RUNNING.md">Running it locally</a> ·
  <a href="CONTRIBUTING.md">Contributing</a> ·
  <a href="PRIVACY.md">Privacy</a>
</p>

## About

You look a word up, and a minute later it's gone. WordCache turns that lookup into a card you'll see again, at the
moment you're about to forget it.

- **Capture:** type a word, or hold the microphone and say it. It's translated on your device and saved as a card.
- **Practice:** short swipe sessions, scheduled by [FSRS](https://github.com/open-spaced-repetition/swift-fsrs) so
  each word comes back just before you'd forget it. Hear any word read aloud.
- **Reminders:** an optional daily reminder, only on days with words to review.
- **Offline and private:** look up and practise words offline without an account or analytics.
- **Pack links:** [wordcache.app](.docs/commands.md#website) hosts packs shared by link. Anyone with the link can read the pack.
- **Synced:** your words and progress sync between your devices through your own private iCloud.
- **Everywhere:** iPhone, iPad, Mac and Apple Watch, 15 languages, light and dark.
- **Open to your AI apps:** on a Mac, an optional local MCP server lets apps such as Claude Code add words, look them
  up and record reviews. It is off by default and never leaves the Mac.

Built with SwiftUI, Apple's Translation and Speech frameworks, and Point-Free's
[sqlite-data](https://github.com/pointfreeco/sqlite-data) for local storage.

## MCP server (Mac)

The Mac app can let AI apps on the same Mac work with your words through the
[Model Context Protocol](https://modelcontextprotocol.io). It is off until you turn it on.

1. Open WordCache on your Mac and choose **WordCache → Settings…** (Command-comma).
2. Open the **MCP Server** tab and turn **MCP Server** on. The tab now shows the server's address, usually
   `http://127.0.0.1:28645/mcp`.
3. Connect your AI app to that address. For Claude Code, copy the command the tab shows and run it in Terminal:

   ```sh
   claude mcp add --transport http wordcache http://127.0.0.1:28645/mcp
   ```

The server runs while WordCache is open, also with its window closed, and stops when you turn the switch off or quit
the app. It listens only on your Mac's own loopback address and has no password, so any app you run on the Mac can
use it while it is on ([PRIVACY.md](PRIVACY.md)).

| Tool | What it does |
|---|---|
| `wordcache_add_word` | Saves a word or short phrase as a new card. The AI app can give the translation; without one the Mac translates on device, if that language pair is installed. |
| `wordcache_search_words` | Lists a language's words, newest first, optionally by text and by stage (new, learning, mastered). |
| `wordcache_list_due_words` | Lists the words due by the end of today and counts the new ones still waiting. |
| `wordcache_record_review` | Records that you remembered or forgot one word, as a swipe in the app does. |
| `wordcache_get_statistics` | Summarises a language: words added, reviews and words mastered over a week, month or year, the stage counts, what is due and your streak. |
| `wordcache_list_languages` | Lists the languages you have words in and the ones the Mac can translate on device, and says which need a translation from the AI app. |

No tool deletes or edits a word.

## Localization

WordCache is localized in these languages:

| Name | Code |
|---|---|
| English | `en` |
| Arabic | `ar` |
| Chinese (Simplified) | `zh-Hans` |
| Chinese (Traditional) | `zh-Hant` |
| French | `fr` |
| German | `de` |
| Hindi | `hi` |
| Italian | `it` |
| Japanese | `ja` |
| Polish | `pl` |
| Portuguese | `pt` |
| Russian | `ru` |
| Spanish | `es` |
| Turkish | `tr` |
| Ukrainian | `uk` |

Each module keeps its strings in `Resources/<code>.lproj/Localizable.strings`, and `mise run ios:check-translations`
checks that every language has every string. See [.docs/localization.md](.docs/localization.md).

Words themselves can be in any language Apple's on-device translation offers; that list is separate from the
languages of the app's own interface.

> If a language has mistakes or is missing, open an issue or a pull request.

## Contributing

You can [review or add a word pack](PACKS.md) directly on GitHub. The [JSON catalog](Core/Services/LearningKit/Resources/StarterPacks.json) ships with the app and works offline.

Bug reports, fixes, tests, docs and translations are welcome. For anything that changes how the app looks or
behaves, open an issue first. [RUNNING.md](RUNNING.md) gets the app running on a simulator or your own iPhone, and
[CONTRIBUTING.md](CONTRIBUTING.md) covers how it's built and how changes land. To report a security issue, see
[SECURITY.md](SECURITY.md).

## Privacy

WordCache collects nothing, apart from an optional tip going through Apple and RevenueCat. Words, translations and your practice history stay in a database on your device and,
when you use iCloud, in your own private iCloud database, which we can't read. Apple
may download translation and speech models the first time you use a language; that's between your device and
Apple. The full policy is in [PRIVACY.md](PRIVACY.md).

## License

The code is licensed under the [Apache License 2.0](LICENSE). The WordCache name and app icon aren't covered by it:
see [NOTICE.md](NOTICE.md). If you ship a modified version, give it a name and icon of its own.
