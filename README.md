<h1 align="center">WordCache</h1>

<p align="center">
  Look up a word once, keep it for good: an offline vocabulary app for iPhone and iPad.
</p>

<p align="center">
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
- **Offline and private:** no account of ours, no server of ours, no analytics. Everything works offline.
- **Synced:** your words and progress sync between your devices through your own private iCloud.
- **Everywhere:** iPhone and iPad, 15 languages, light and dark.

Built with SwiftUI, Apple's Translation and Speech frameworks, and Point-Free's
[sqlite-data](https://github.com/pointfreeco/sqlite-data) for local storage.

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
