import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "RemindersKit",
    destinations: allDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .external(name: "FactoryKit"),
    ],
    mainActorByDefault: false,
    buildableFolders: ["Sources", "Resources"],
    hasTests: true,
    testDependencies: [
        .external(name: "CustomDump")
    ],
)
