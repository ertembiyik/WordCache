# WordCache VERSION

Copy this file to `releases/X.Y.Z.md` and replace VERSION. For every row, replace
`[ ]` with `[x]` and append evidence after the dash. Give the OS, device or window size,
result and a capture or test report reference. Use sample data only. A build alone does
not prove the feature works. Leave failures and untested rows unchecked. Recheck changed
flows if the candidate changes. Record intentional differences and who approved them.

## Before tagging

- [ ] Changes —
- [ ] iPhone —
- [ ] iPhone Duo closed —
- [ ] iPhone Duo open —
- [ ] iPad portrait —
- [ ] iPad landscape —
- [ ] Mac —
- [ ] Watch —
- [ ] Upgrade and sync —
- [ ] Automation —
- [ ] Store media —
- [ ] Release scope —

Compare with the last live build on **each** platform. Under Changes list every changed
feature and its expected behavior on each device. Include links to the coverage matrix
or record the outcomes directly in each device row. Explain any intentional exception.

| Surface | Verify on the release candidate |
| --- | --- |
| iPhone, both Duo layouts, both iPad orientations, Mac | Start fresh and upgrade. Capture a word by typing and speech. Filter Words by source and stage. Add to a pack, search, create, share and import. Study one and multiple packs, flip, grade, check progress, reminders and statistics. |
| Duo | Open and close mid-session and while editing. Keep the card, draft, selection and navigation path. Check safe areas and keyboard. |
| iPad | Rotate with a sheet open. Check split widths, top tabs, popovers, card sizes and scrolling. |
| Mac | Sidebar, shortcuts, filters and counts, narrow and wide windows, settings, file and link opening, local tools. |
| Watch | Install the companion, sync words and packs, check visibility, turn pages with the crown, grade with the buttons and Double Tap, check totals, reminders and complication refresh. Record which phone features have no Watch equivalent. |
| Upgrade and sync | Preserve existing words, examples, reviews and schedules. Check offline edits and two-way sync. Verify production schema, signing, app groups, universal links and a shared pack round trip. |
| Automation | Record lint, format, translation and pack checks, relevant tests, and builds for iOS, watchOS and macOS. |
| Store media | Compare every listing with current navigation and features. Review localized contact sheets, RTL, clipping, device frames, header and search artwork, release notes, privacy and support links. Record refreshed or retained sets and why. |
| Release scope | List versions and builds planned for iPhone/iPad/Duo with embedded Watch, and the separate Mac upload. Explain any platform held back. |

## After upload

Record actual build IDs, processing, submission and release state separately for iOS and
macOS. Verify the Watch companion in the uploaded build. Check live listings and smoke
test installs after release. Never infer another platform's status from the iOS submission.
