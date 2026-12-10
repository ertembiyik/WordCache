# Contributing to WordCache

Thanks for wanting to help. This app is small and opinionated, so a few minutes here saves both of us time.

Security issues don't go in issues or pull requests: see [SECURITY.md](SECURITY.md).

## Ask first

Some changes are welcome straight away, as a pull request:

- bug and crash fixes,
- tests,
- docs, including the `AGENTS.md` files,
- translations from native speakers,
- accessibility fixes (VoiceOver, Dynamic Type, contrast),
- performance work that comes with a measurement.

**Open an issue first** for anything else:

- a new feature;
- anything that changes how the app looks or behaves, such as layout, copy, icons, navigation, animation or
  settings;
- a new dependency;
- anything that would send data off the device. WordCache has no server, no account and no analytics, and that's
  the point; a change that adds any of them won't be merged.

The screens and their wording are deliberate. A pull request that changes them without an agreed issue gets closed,
however good the code is.

## Setting up

[RUNNING.md](RUNNING.md) gets the app running. Every command is in [.docs/commands.md](.docs/commands.md).

## How it's built

### Offline-first

Words, practice history and settings live in a local SQLite database (Point-Free's
[sqlite-data](https://github.com/pointfreeco/sqlite-data) on GRDB). Screens observe it directly, so they show the
same thing after a relaunch, with no network at all. Translation uses Apple's on-device Translation framework,
dictation Apple's Speech framework, and pronunciation `AVSpeechSynthesizer`. Practice is scheduled with
[FSRS](https://github.com/open-spaced-repetition/swift-fsrs).

### SwiftUI and Observation

SwiftUI throughout, with state in `@Observable` models. No Combine, `@Published` or `ObservableObject` (lint rules
enforce it). Dependencies are injected with [FactoryKit](https://github.com/hmlongco/Factory).

### Small modules with one direction

[Tuist](https://tuist.dev) modules in tiers, each depending only on the tiers below it: Models
(`Core/Models`) → Services (`Core/Services`) → UI (`Core/UI`) → Features (`Features`) → the app (`WordCache`).
Features never import each other; the app wires them together.

### Docs for people and agents

Modules carry an `AGENTS.md`: what it owns, its entry points and its rules. [AGENTS.md](AGENTS.md) indexes them all,
and `mise run repo:verify-docs` keeps the index complete. They're written to be read by people and by coding agents
alike.

## Making a change

- **One pull request does one thing.** Small ones get reviewed fastest.
- **Read the `AGENTS.md` of the module you touch.** If your change makes it wrong, update it in the same pull
  request.
- **Style:** explicit `self.`, 4-space indents, trailing commas in multi-line lists, `os.Logger` instead of `print`.
  `mise run ios:format`, then `mise run ios:lint`. The build has no warnings, and it stays that way.
  `pre-commit install` runs the checks on every commit.
- **Tests:** change behaviour, add a test for it; fix a bug, add the test that would have caught it. Tests use Swift
  Testing, with no sleeps (a lint rule enforces it). `mise run ios:test` runs them.
- **Strings:** a new string goes in the module's `Resources/en.lproj/Localizable.strings` with a comment for
  translators, and in every other language's `.lproj` too (`appLanguages` in
  `Tuist/ProjectDescriptionHelpers/Resources.swift`; `mise run ios:check-translations`). If you can't translate one,
  put the English in and say so in the pull request. Use Tuist's generated `<Module>Strings`, never a raw key.
- **Commits:** a short summary that starts with the area (`Learn: …`, `Capture: …`), then a body that says why.

## Coding agents

The repository is set up for them: `AGENTS.md` everywhere. Using one is fine, as long as you've read, run and
understood everything you send. Say in the pull request which parts an agent wrote. Large unreviewed changes get
closed.

## Licensing

Your contribution is licensed under this repository's licence, the [Apache License 2.0](LICENSE) (section 5: anything
you submit is under its terms). Send only changes you wrote or have the right to submit under that licence. The
WordCache name and app icon keep their own terms ([NOTICE.md](NOTICE.md)).

## Conduct

Everyone here follows the [Code of Conduct](CODE_OF_CONDUCT.md).
