import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "LearningKit",
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
        .external(name: "FSRS"),
    ],
    hasTests: true,
    testDependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
