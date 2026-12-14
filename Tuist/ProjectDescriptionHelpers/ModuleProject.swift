import ProjectDescription

/// iPhone, iPad and Mac share the app target; Apple Watch has its own.
public let appDestinations: Destinations = [.iPhone, .iPad, .mac]

/// For modules the Watch app uses too.
public let allDestinations: Destinations = [.iPhone, .iPad, .mac, .appleWatch]

/// A module builds for iOS alone unless it says otherwise; its tests default to iOS.
public func moduleProject(name: String,
                          destinations: Destinations = .iOS,
                          dependencies: [TargetDependency],
                          mainActorByDefault: Bool = false,
                          buildableFolders: [BuildableFolder] = ["Sources"],
                          additionalBaseSettings: SettingsDictionary = [:],
                          hasTests: Bool = false,
                          testDestinations: Destinations = .iOS,
                          testDependencies: [TargetDependency] = []) -> Project {
    let bundlePrefix = "com.ertembiyik.wordcache"

    var moduleBase = staticFrameworkSettings
    if mainActorByDefault {
        moduleBase = moduleBase.merging(mainActorIsolation)
    }
    moduleBase = moduleBase.merging(additionalBaseSettings)

    var targets: [Target] = [
        .target(
            name: name,
            destinations: destinations,
            product: .staticFramework,
            bundleId: "\(bundlePrefix).\(name)",
            deploymentTargets: deploymentTargets(for: destinations),
            buildableFolders: buildableFolders,
            dependencies: dependencies,
            settings: .settings(base: moduleBase, defaultSettings: .recommended),
        )
    ]

    if hasTests {
        targets.append(
            .target(
                name: "\(name)Tests",
                destinations: testDestinations,
                product: .unitTests,
                bundleId: "\(bundlePrefix).\(name)Tests",
                deploymentTargets: deploymentTargets(for: testDestinations),
                buildableFolders: ["Tests"],
                dependencies: [.target(name: name)] + testDependencies,
                settings: .settings(
                    base: swift6Settings.merging(["ENABLE_TESTING_SEARCH_PATHS": "YES"]),
                    defaultSettings: .recommended,
                ),
            )
        )
    }

    let scheme: Scheme =
        if hasTests {
            .scheme(
                name: name,
                buildAction: .buildAction(targets: ["\(name)", "\(name)Tests"]),
                testAction: .targets(["\(name)Tests"], configuration: "Debug", options: testActionOptions),
            )
        } else {
            .scheme(name: name, buildAction: .buildAction(targets: ["\(name)"]))
        }

    return Project(
        name: name,
        options: projectOptions(),
        settings: .settings(
            base: projectSettings,
            configurations: [debugConfiguration(), releaseConfiguration()],
        ),
        targets: targets,
        schemes: [scheme],
        resourceSynthesizers: resourceSynthesizers,
    )
}
