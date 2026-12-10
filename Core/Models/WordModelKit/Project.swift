import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "WordModelKit",
    destinations: allDestinations,
    dependencies: [
        .external(name: "SQLiteData"),
        .external(name: "Dependencies"),
        .external(name: "FactoryKit"),
    ],
    hasTests: true,
    testDependencies: [
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
