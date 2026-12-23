import ProjectDescription
import ProjectDescriptionHelpers

/// The project's xcconfigs name the iPhone app's icons; the Watch targets have one of their own, or none.
let watchTargetSettings = Settings.settings(
    base: swift6Settings.merging(mainActorIsolation).merging([
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES": "",
    ]),
    defaultSettings: .recommended(excluding: ["ASSETCATALOG_COMPILER_APPICON_NAME"]),
)

let project = Project(
    name: "WordCache",
    options: projectOptions(),
    settings: .settings(
        base: projectSettings,
        configurations: [
            debugConfiguration(xcconfig: "../xcconfigs/Debug.xcconfig"),
            releaseConfiguration(xcconfig: "../xcconfigs/Release.xcconfig"),
        ],
    ),
    targets: [
        .target(
            name: "WordCache",
            destinations: appDestinations,
            product: .app,
            bundleId: "$(BUNDLE_ID)",
            deploymentTargets: deploymentTargets(for: appDestinations),
            infoPlist: .extendingDefault(with: [
                "CFBundleDisplayName": "$(BUNDLE_DISPLAY_NAME)",
                // Releases set both from the tag (`ios:release`); the xcconfig holds the defaults for other builds.
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "ITSAppUsesNonExemptEncryption": false,
                "NSMicrophoneUsageDescription": "WordCache listens while you hold the microphone button, so you can say a word instead of typing it.",
                "NSPhotoLibraryAddUsageDescription": "WordCache saves the statistics card you choose to your photo library.",
                "CFBundleURLTypes": [["CFBundleURLSchemes": ["wordcache"]]],
                "UTExportedTypeDeclarations": [[
                    "UTTypeIdentifier": "app.wordcache.pack",
                    "UTTypeConformsTo": ["public.json"],
                    "UTTypeTagSpecification": ["public.filename-extension": ["wordpack"]],
                ]],
                "CFBundleDocumentTypes": [[
                    "CFBundleTypeName": "WordCache",
                    "CFBundleTypeRole": "Viewer",
                    "LSHandlerRank": "Owner",
                    "LSItemContentTypes": ["app.wordcache.pack"],
                ]],
                "LSSupportsOpeningDocumentsInPlace": true,
                "LSApplicationQueriesSchemes": ["instagram-stories"],
                "InstagramAppID": "$(INSTAGRAM_APP_ID)",
                "RevenueCatAPIKey": "$(REVENUECAT_API_KEY)",
                "NSSpeechRecognitionUsageDescription": "WordCache turns the word you say into text on your device.",
                "LSApplicationCategoryType": "public.app-category.education",
                "UILaunchScreen": [:],
                // iCloud wakes the app with a silent push when another device changes a word.
                "UIBackgroundModes": ["remote-notification"],
                "UIApplicationSceneManifest": [
                    "UIApplicationSupportsMultipleScenes": true,
                    "UISceneConfigurations": [:],
                ],
                "UISupportedInterfaceOrientations~ipad": [
                    "UIInterfaceOrientationPortrait",
                    "UIInterfaceOrientationPortraitUpsideDown",
                    "UIInterfaceOrientationLandscapeLeft",
                    "UIInterfaceOrientationLandscapeRight",
                ],
            ]),
            buildableFolders: ["Sources", "Resources"],
            // iOS.entitlements, or Mac.entitlements with the sandbox: `CODE_SIGN_ENTITLEMENTS` in Common.xcconfig.
            dependencies: [
                .project(target: "WordModelKit", path: "../Core/Models/WordModelKit"),
                .project(target: "LearningKit", path: "../Core/Services/LearningKit"),
                .project(target: "ExamplesKit", path: "../Core/Services/ExamplesKit"),
                .project(target: "SpeechKit", path: "../Core/Services/SpeechKit"),
                .project(target: "RemindersKit", path: "../Core/Services/RemindersKit"),
                .project(target: "TipJarKit", path: "../Core/Services/TipJarKit"),
                .project(target: "ComponentKit", path: "../Core/UI/ComponentKit"),
                .project(target: "WordsKit", path: "../Features/WordsKit"),
                .project(target: "LearnKit", path: "../Features/LearnKit"),
                .project(target: "CaptureKit", path: "../Features/CaptureKit"),
                .project(target: "SettingsKit", path: "../Features/SettingsKit"),
                .project(target: "StatsKit", path: "../Features/StatsKit"),
                .project(target: "OnboardingKit", path: "../Features/OnboardingKit"),
                .project(target: "MCPServerKit", path: "../Core/Services/MCPServerKit", condition: .when([.macos])),
                .external(name: "SQLiteData"),
                .external(name: "FactoryKit"),
                .external(name: "NavigatorUI"),
                .target(name: "WordCacheWatch", condition: .when([.ios])),
            ],
            settings: .settings(
                base: swift6Settings.merging(mainActorIsolation),
                defaultSettings: .recommended(excluding: ["ASSETCATALOG_COMPILER_APPICON_NAME"]),
            ),
        ),
        .target(
            name: "WordCacheWatch",
            destinations: [.appleWatch],
            product: .app,
            bundleId: "$(WATCH_BUNDLE_ID)",
            deploymentTargets: .watchOS("26.0"),
            infoPlist: .extendingDefault(with: [
                "CFBundleDisplayName": "$(BUNDLE_DISPLAY_NAME)",
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "ITSAppUsesNonExemptEncryption": false,
                "CFBundleLocalizations": .array(appLanguages.map { .string($0) }),
                "WKApplication": true,
                "WKCompanionAppBundleIdentifier": "$(BUNDLE_ID)",
                // iCloud wakes the Watch app with a silent push when another device changes a word.
                "UIBackgroundModes": ["remote-notification"],
                "AppGroupIdentifier": "$(APP_GROUP)",
            ]),
            // The DEBUG sample words are the iPhone app's.
            sources: ["Sources/SampleWords.swift"],
            buildableFolders: ["Watch/Sources", "Watch/Resources"],
            entitlements: .dictionary([
                "aps-environment": "$(APS_ENVIRONMENT)",
                "com.apple.developer.icloud-container-identifiers": ["$(ICLOUD_CONTAINER)"],
                "com.apple.developer.icloud-services": ["CloudKit"],
                "com.apple.security.application-groups": ["$(APP_GROUP)"],
            ]),
            dependencies: [
                .project(target: "WordModelKit", path: "../Core/Models/WordModelKit"),
                .project(target: "LearningKit", path: "../Core/Services/LearningKit"),
                .project(target: "RemindersKit", path: "../Core/Services/RemindersKit"),
                .project(target: "SpeechKit", path: "../Core/Services/SpeechKit"),
                .project(target: "WatchLearnKit", path: "../Features/WatchLearnKit"),
                .external(name: "SQLiteData"),
                .external(name: "FactoryKit"),
                .target(name: "WordCacheWatchWidgets"),
            ],
            settings: watchTargetSettings,
        ),
        .target(
            name: "WordCacheWatchWidgets",
            destinations: [.appleWatch],
            product: .appExtension,
            bundleId: "$(WATCH_BUNDLE_ID).widgets",
            deploymentTargets: .watchOS("26.0"),
            infoPlist: .extendingDefault(with: [
                "CFBundleDisplayName": "$(BUNDLE_DISPLAY_NAME)",
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "NSExtension": ["NSExtensionPointIdentifier": "com.apple.widgetkit-extension"],
                "AppGroupIdentifier": "$(APP_GROUP)",
            ]),
            buildableFolders: ["WatchWidgets/Sources", "WatchWidgets/Resources"],
            entitlements: .dictionary([
                "com.apple.security.application-groups": ["$(APP_GROUP)"]
            ]),
            dependencies: [
                .project(target: "DueForecastKit", path: "../Core/Models/DueForecastKit")
            ],
            settings: watchTargetSettings,
        ),
    ],
    resourceSynthesizers: resourceSynthesizers,
)
