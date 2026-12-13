import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "StatsKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .project(target: "ComponentKit", path: "../../Core/UI/ComponentKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources"],
    hasTests: true,
    testDependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .external(name: "SQLiteData"),
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
