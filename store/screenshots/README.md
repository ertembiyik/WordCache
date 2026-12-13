# Store screenshots

Run `bun install --frozen-lockfile` and `bun run render` here on macOS with Google Chrome and ImageMagick installed. Append `iphone`, `ipad` or `mac` to render a single set.

The numbered RGB PNGs in each platform folder under `out/` are the store frames. The three PNGs directly under `out/` are contact sheets.

Edit the headlines, order, stage colours and device placement in `src/render.ts`. The layout lives in `src/frame.html` and `src/style.css`. The iPhone uses the site's [Apple bezel](../../site/src/assets/apple/NOTE.md).

Keep the app captures in `raw/` unmodified. For new captures, launch the Debug app with `-seedSampleWords` on an empty database. Use the release display name on iPad because the system shows it in the status bar. The schedule comes from the introduction after the first practice card.

The statistics frames show two separate crops from each platform’s original capture. The top crop shows the period and stage totals, the lower one shows All Time. Check both crop boundaries in `src/style.css` when replacing a capture. The Mac agents frame uses the actual MCP Server settings window in dark mode.
