import { bindings, defineConfig } from "cf/config";

export default defineConfig({
  accountId: "ae0e21fb4fba4d29c1c583f473358720",
  worker: {
    name: "wordcache-site",
    compatibilityDate: "2026-11-13",
    domains: ["wordcache.app"],
    workersDev: false,
    entrypoint: "./src/worker/index.ts",
    assets: {
      htmlHandling: "auto-trailing-slash",
      notFoundHandling: "404-page",
      runWorkerFirst: ["/api/packs", "/api/packs/*", "/p/*", "/.well-known/apple-app-site-association"],
    },
    env: {
      ASSETS: bindings.assets(),
      PACKS: bindings.kv(),
      PACK_CREATES: bindings.rateLimit({ namespace: "73101", simple: { limit: 10, period: 60 } }),
    },
  },
});
