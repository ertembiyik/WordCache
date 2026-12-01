import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "LearnKit",
    dependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .project(target: "SpeechKit", path: "../../Core/Services/SpeechKit"),
        .project(target: "RemindersKit", path: "../../Core/Services/RemindersKit"),
        .project(target: "ComponentKit", path: "../../Core/UI/ComponentKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources"],
)
