import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "MCPServerKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Services/LearningKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
        .external(name: "MCP"),
    ],
    hasTests: true,
    testDependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Services/LearningKit"),
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
