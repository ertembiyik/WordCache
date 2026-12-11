import sitemap from "@astrojs/sitemap";
import { defineConfig } from "astro/config";

export default defineConfig({
  site: "https://wordcache.app",
  output: "static",
  devToolbar: { enabled: false },
  integrations: [sitemap()],
  // One small stylesheet: inlining it removes the only render-blocking request.
  build: { inlineStylesheets: "always" },
});
