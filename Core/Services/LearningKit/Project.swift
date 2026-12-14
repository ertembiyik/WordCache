import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "LearningKit",
    destinations: allDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "DueForecastKit", path: "../../Models/DueForecastKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
        .external(name: "FSRS"),
    ],
    buildableFolders: ["Sources", "Resources"],
    hasTests: true,
    testDependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "DueForecastKit", path: "../../Models/DueForecastKit"),
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
