import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "ComponentKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Models/WordModelKit")
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources", "Placeholders"],
)
