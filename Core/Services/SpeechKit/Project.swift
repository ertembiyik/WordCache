import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "SpeechKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit"),
        .external(name: "FactoryKit"),
    ],
    buildableFolders: ["Sources", "Resources"],
    hasTests: true,
)
