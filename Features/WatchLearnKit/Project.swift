import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "WatchLearnKit",
    destinations: [.appleWatch],
    dependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "DueForecastKit", path: "../../Core/Models/DueForecastKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources", "../../Core/UI/ComponentKit/Placeholders"],
)
