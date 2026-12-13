# Store screenshots

Run `bun install --frozen-lockfile` here on macOS with Google Chrome and ImageMagick installed. Supply the original captures locally, then run `bun run render ipad fr` for the French iPad set, for example. The arguments are the platform (`iphone`, `ipad`, `watch` or `mac`) and the listing code (defaults to `en`). Mac is English only.

`out/index.json` maps each listing code to an object with `iphone`, `ipad` and `watch` arrays. Each array lists the numbered RGB PNGs in display order, relative to `out/`. An empty array means that set has no exports. The contact sheets are separate, at `out/<code>/<platform>.png`. The original reference sets directly under `out/` are outside the index.

Headline translations are in `src/copy.ts`. Edit the order, stage colours and device placement in `src/render.ts`, and the layout in `src/frame.html` and `src/style.css`. The iPhone uses the site's [Apple bezel](../../site/src/assets/apple/NOTE.md).

## Capture

Start with an empty Debug database per listing. Launch with `-AppleLanguages "(fr)" -AppleLocale fr_FR -seedSampleWords -sampleListing fr`, substituting the listing language and locale. English listings learn Spanish. All others learn English. Use the release display name and set the time to 9:41 on iPad.

Save unmodified captures as `raw/<code>/<platform>/<slug>.png` using the frame slugs in the renderer. Localized raw captures are temporary and are removed after export. The Mac uses `raw/mac/`.

- On iPhone, the schedule comes from the introduction after the first practice card.
- On a 13-inch iPad, capture Words, the question and Settings → Statistics in portrait at 2064 × 2752. Turn the same card over and capture the answer in dark mode in landscape at 2752 × 2064.
- The statistics frames use two crops. On iPad in Arabic and Hindi, scroll to the bottom and save a second capture as `totals.png`. Check that the period, stage totals and All Time rows fit in each language.
- On Apple Watch Ultra 3, capture Statistics, the game with a card and Words at 422 × 514 as `statistics.png`, `game.png` and `words.png`. For Arabic, set the Watch system language to Arabic and restart it before capture so the clock moves to the left, clear of the page title. The Watch contact sheets show each export at actual size.
- The Mac agents frame uses the MCP Server settings window in dark mode.
