import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "ExamplesKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "LearningKit", path: "../LearningKit"),
        .external(name: "FactoryKit"),
    ],
    hasTests: true,
    testDestinations: appDestinations,
    testDependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .project(target: "LearningKit", path: "../LearningKit"),
        .external(name: "DependenciesTestSupport"),
        .external(name: "CustomDump"),
    ],
)
