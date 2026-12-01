import ProjectDescription
import ProjectDescriptionHelpers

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
            destinations: [.iPhone, .iPad],
            product: .app,
            bundleId: "$(BUNDLE_ID)",
            deploymentTargets: deploymentTargets,
            infoPlist: .extendingDefault(with: [
                "CFBundleDisplayName": "$(BUNDLE_DISPLAY_NAME)",
                // Releases set both from the tag (`ios:release`); the xcconfig holds the defaults for other builds.
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "ITSAppUsesNonExemptEncryption": false,
                "NSMicrophoneUsageDescription": "WordCache listens while you hold the microphone button, so you can say a word instead of typing it.",
                "NSSpeechRecognitionUsageDescription": "WordCache turns the word you say into text on your device.",
                "UILaunchScreen": [:],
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
            dependencies: [
                .project(target: "WordModelKit", path: "../Core/Models/WordModelKit"),
                .project(target: "LearningKit", path: "../Core/Services/LearningKit"),
                .project(target: "SpeechKit", path: "../Core/Services/SpeechKit"),
                .project(target: "RemindersKit", path: "../Core/Services/RemindersKit"),
                .project(target: "ComponentKit", path: "../Core/UI/ComponentKit"),
                .project(target: "WordsKit", path: "../Features/WordsKit"),
                .project(target: "LearnKit", path: "../Features/LearnKit"),
                .project(target: "CaptureKit", path: "../Features/CaptureKit"),
                .project(target: "SettingsKit", path: "../Features/SettingsKit"),
                .external(name: "SQLiteData"),
                .external(name: "FactoryKit"),
            ],
            settings: .settings(
                base: swift6Settings.merging(mainActorIsolation),
                defaultSettings: .recommended(excluding: ["ASSETCATALOG_COMPILER_APPICON_NAME"]),
            ),
        )
    ],
    resourceSynthesizers: resourceSynthesizers,
)
