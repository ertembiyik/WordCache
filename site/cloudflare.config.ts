import { defineConfig } from "cf/config";

// An assets-only Worker: `cf deploy dist` uploads Astro's build. Production lives on wordcache.app only.
export default defineConfig({
  accountId: "ae0e21fb4fba4d29c1c583f473358720",
  worker: {
    name: "wordcache-site",
    compatibilityDate: "2026-11-13",
    domains: ["wordcache.app"],
    workersDev: false,
    assets: { htmlHandling: "auto-trailing-slash", notFoundHandling: "404-page" },
  },
});
