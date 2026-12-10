# TipJarKit

**Purpose:** tips for the app: one-off consumable purchases that unlock nothing (App Review 3.1.1 allows tipping the developer), sold through RevenueCat. The only module that imports RevenueCat, and the only place the app talks to a service that isn't Apple's.
**Tier:** Services (nonisolated)
**Project deps:** none (packages: FactoryKit, RevenueCat)
**Public Factory keys:** `Container.tipJarManager` (`.live`; `.preview` in previews and tests)
**Entry points:**
- `TipJarManager` — `isAvailable` (the build has a RevenueCat key), `configure()` (once at launch, from `AppDelegate`; again does nothing), `tips()` (RevenueCat's `tips` offering, cheapest first, as `Tip`: package id, the store's localized title and price) and `buy(_:)` (`TipOutcome`: `paid`, `cancelled`, or `pending` while Ask to Buy waits for a parent). `tips()` and `buy(_:)` throw `notConfigured` before `configure()`, rather than trapping.

## Rules

- The key is the build setting `REVENUECAT_API_KEY` (Info.plist `RevenueCatAPIKey`): RevenueCat's Test Store key for Debug, so nothing is charged, and the App Store key for Release. Both are public SDK keys; never put a secret (`sk_`) key in the app. Without a key `isAvailable` is false and Settings hides the Support row.
- The app calls `configure()` at launch, so RevenueCat finishes a purchase a past launch left unfinished.
- Tips are anonymous: no account or identifier of ours is attached. The privacy manifest and PRIVACY.md say what RevenueCat receives; change them with any change here.
- Call it "Support" or "Tip", never "Donate": App Review 3.2.2(iv) keeps fundraising for approved nonprofits.
