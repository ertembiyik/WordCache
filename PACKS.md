# Reviewing a pack

Open the [catalog](Core/Services/LearningKit/Resources/StarterPacks.json), search for a title or key, and use the pencil button to propose an edit in a pull request. No Apple tools are required. The catalog is bundled with each release. Editing it leaves existing saved copies alone.

Each position in the language lists is one card. Read across languages in both directions. Check that the meaning, tone, formality and speaker fit the same situation. Flag regional slang or a literal translation that a native speaker wouldn't use. Mention the pack key, languages and card number in your review. Say which languages you actually checked.

## Adding a pack

1. Copy the `karaoke` object into the end of `packs`. Give it a permanent, unique lowercase key with hyphens. Keep existing keys stable because they identify saved packs.
2. Give it a short English `title`, a `level` of `intermediate` or `advanced`, and one `topic` from `chat`, `entertainment`, `travel`, `food`, `work`, `relationships`, or `shopping`. Add translations under `localizedTitles`, keyed by [interface language](.docs/localization.md). For example, `{"ru": "В караоке", "de": "Karaokeabend"}`. Omit translations you don't have. The app falls back to `title` when the interface language is missing. The original 25 packs use localized titles and levels supplied by the app.
3. Choose an optional folder `icon` from [WordPack.Icon](Core/Models/WordModelKit/Sources/WordPack.swift) using its symbol name. For Food and Entertainment, `artwork` can specify a larger SF Symbol. Omit both fields for the defaults.
4. Write at least five original cards for one situation. Include two or more complete language lists in `words`. Use language codes from the first pack. Omit languages you haven't translated. The app shows a pack only when both selected languages are available.
5. Run `mise run ios:check-packs` from the project root or let the pull request check run. It checks structure, IDs, lengths and duplicates within each language list. A fluent reader still needs to verify meaning and naturalness.

To compare one pack side by side with jq, run this from the project root.

```sh
jq -r '.packs[] | select(.key == "karaoke") | .words | [.en,.de,.ru] | transpose[] | @tsv' Core/Services/LearningKit/Resources/StarterPacks.json
```
