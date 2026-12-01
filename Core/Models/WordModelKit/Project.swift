import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "WordModelKit",
    dependencies: [
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
    ],
    hasTests: true,
    testDependencies: [
        .external(name: "CustomDump")
    ],
)
