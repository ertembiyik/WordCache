# WordCache VERSION

Copy this to `releases/X.Y.Z.md` and replace VERSION. Compare each platform with its
last public version. Include changes carried forward by platforms that skipped a release.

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

## What to check

Review every platform for missing behavior, including shared code, resources and
platform-specific entry points. Test the flows affected by this release wherever
they run. For each row, record what you checked, the result and evidence after the
dash. Mark it `[x]` once verified. For an unaffected row, cite the comparison or
existing result that establishes why no new test is needed. Leave failures and
untested changes unchecked.

A change to a shared screen calls for checking that screen on each supported
layout. For example, verify a new practice action from Learn and Packs, including
the Mac keyboard path and any Watch equivalent. Check folding and rotation if
layout or state can change. A copy correction can be checked in the affected
locales using the rendered screens. Reuse relevant evidence when the code and
inputs it covers are unchanged. No blanket rebuild or full regression run is required.

Test upgrades and two-way sync when changes affect stored or shared data.
Record relevant automated checks. Compare listing text, artwork and screenshots
with the features being shipped. For updated images inspect the localized sheets
for clipping, direction and correct device frames. Use sample data.

## Distribution

Record the versions, builds and platforms shipping or held back. After upload,
verify processing, submission and release separately for iOS and Mac. Check the
embedded Watch companion and confirm published versions on the live storefront.
