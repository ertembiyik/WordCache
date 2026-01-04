import ProjectDescription

let project = Project(
  name: "WordCache",
  targets: [
    .target(
      name: "WordCache",
      destinations: [.iPhone, .iPad],
      product: .app,
      bundleId: "$(BUNDLE_ID)",
      deploymentTargets: .iOS("26.0"),
      infoPlist: .extendingDefault(
        with: [
          "ITSAppUsesNonExemptEncryption": false,
          "UILaunchScreen": [
            "UIColorName": "",
            "UIImageName": "",
          ],
          "UIApplicationSceneManifest": [
            "UISceneConfigurations": [
              "UIWindowSceneSessionRoleApplication": [
                [
                  "UISceneConfigurationName": "Default Configuration",
                  "UISceneDelegateClassName": "$(PRODUCT_MODULE_NAME).SceneDelegate",
                ]
              ]
            ],
            "UIApplicationSupportsMultipleScenes": true,
          ],
          "LSRequiresIPhoneOS": false,
          "CFBundleDisplayName": "$(BUNDLE_DISPLAY_NAME)",
          "CFBundleName": "$(BUNDLE_NAME)",
          "BUNDLE_ID": "$(BUNDLE_ID)",
          "BUNDLE_DISPLAY_NAME": "$(BUNDLE_DISPLAY_NAME)",
          "BUNDLE_NAME": "$(BUNDLE_NAME)",
        ]
      ),
      sources: ["WordCache/Sources/**"],
      resources: [
        "WordCache/Resources/**",
        "WordCache/Supporting Files/*.bundle",
      ],
      entitlements: nil,
      dependencies: [
        .external(name: "FactoryKit"),
        .external(name: "Shimmer"),
        .external(name: "NavigatorUI"),
        .external(name: "SQLiteData"),
        .external(name: "Pow"),
        .external(name: "UniversalGlass"),
        .external(name: "SwiftUIIntrospect"),
      ],
      settings: .settings(
        base: .init()
          .currentProjectVersion("9999")
          .marketingVersion("1.0.0"),
        configurations: [
          .debug(
            name: "Debug",
            xcconfig: "./xcconfigs/Debug.xcconfig"
          ),
          .release(
            name: "Release",
            xcconfig: "./xcconfigs/Release.xcconfig"
          ),
        ],
        defaultSettings: .recommended(excluding: ["ASSETCATALOG_COMPILER_APPICON_NAME"])
      )
    )
  ],
  schemes: [
    .scheme(
      name: "Debug",
      shared: true,
      buildAction: .buildAction(
        targets: [.target("WordCache")]
      ),
      runAction: .runAction(executable: "WordCache")
    ),
    .scheme(
      name: "Release",
      shared: true,
      buildAction: .buildAction(
        targets: [.target("WordCache")]
      ),
      runAction: .runAction(configuration: .release, executable: "WordCache")
    ),
  ],
  additionalFiles: [
    "xcconfigs/Common.xcconfig",
    "xcconfigs/Debug.xcconfig",
    "xcconfigs/Release.xcconfig",
  ],
  resourceSynthesizers: [
    .strings(),
    .assets(),
    .plists(),
    .fonts(),
    .json()
]
)
