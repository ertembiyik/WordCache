import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "SettingsKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .project(target: "ExamplesKit", path: "../../Core/Services/ExamplesKit"),
        .project(target: "RemindersKit", path: "../../Core/Services/RemindersKit"),
        .project(target: "TipJarKit", path: "../../Core/Services/TipJarKit"),
        .project(target: "MCPServerKit", path: "../../Core/Services/MCPServerKit", condition: .when([.macos])),
        .project(target: "ComponentKit", path: "../../Core/UI/ComponentKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources"],
)
