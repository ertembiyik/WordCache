# Store screenshots

Run `bun install --frozen-lockfile` here on macOS with Google Chrome and ImageMagick installed. Supply the original captures locally, then run `bun run render ipad fr` for the French iPad set, for example. The arguments are the platform (`iphone`, `duo`, `ipad`, `watch` or `mac`) and the listing code (defaults to `en`). To refresh specific frames, append their slugs, for example `bun run render iphone fr words packs swipe private`. The renderer rebuilds the contact sheet and requires every retained frame to exist at its current position. After a reorder, update the numbered filenames and index before reusing existing frames.

`out/index.json` maps each listing code to an object with `iphone`, `duo`, `ipad`, `watch` and `mac` arrays. Each array lists the numbered RGB PNGs in display order, relative to `out/`. An empty array means that set has no exports. The contact sheets are separate, at `out/<code>/<platform>.png`. The original reference sets directly under `out/` are outside the index.

Headline translations are in `src/copy.ts`. Edit the order, stage colours and device placement in `src/render.ts`, and the layout in `src/frame.html` and `src/style.css`. The iPhone uses the site's [Apple bezel](../../site/src/assets/apple/NOTE.md).

## Capture

Start with an empty Debug database per listing. Launch with `-AppleLanguages "(fr)" -AppleLocale fr_FR -seedSampleWords -sampleListing fr`, substituting the listing language and locale. English listings learn Spanish. All others learn English. Use the release display name and set the time to 9:41 on iPad.

Save unmodified captures as `raw/<code>/<platform>/<slug>.png` using the frame slugs in the renderer. Localized raw captures are temporary and are removed after export. Only the English Mac set uses `raw/mac/`.

- On iPhone, capture Words and Packs first. The schedule comes from the introduction after the first practice card.
- On a 13-inch iPad, capture Words, Packs, the question and Settings → Statistics in portrait at 2064 × 2752. Turn the same card over and capture the answer in dark mode in landscape at 2752 × 2064.
- The statistics frames use two crops. On iPad in Arabic and Hindi, scroll to the bottom and save a second capture as `totals.png`. Check that the period, stage totals and All Time rows fit in each language.
- On Apple Watch Ultra 3, capture Statistics, the game with a card and Words at 422 × 514 as `statistics.png`, `game.png` and `words.png`. For Arabic, set the Watch system language to Arabic and restart it before capture so the clock moves to the left, clear of the page title. The Watch contact sheets show each export at actual size.
- On iPhone Duo, capture Words, Packs and Learn on the open display at 2853 × 2007. Save as `words.png`, `packs.png` and `learn.png`, then run `bun run render duo <code>`. Check the localized headline, stage colour, complete frame and side controls on all three exports. Only upload the numbered files from `out/<code>/duo/`.
- On Mac, capture Words, Packs, Learn and Statistics in a light window with the sidebar open at 1060 × 650 points. Use the same sample languages as on iPhone. Show translations and select Added for the month in Statistics. For Arabic, launch with `-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES` and confirm the sidebar is on the right.
- Review each contact sheet against the real screens, including navigation, translations, RTL layout and legibility. Confirm the final image order in App Store Connect for each device and language. The separate product page header and search images live in `../artwork/`.
