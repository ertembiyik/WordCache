import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "CaptureKit",
    destinations: appDestinations,
    dependencies: [
        .project(target: "WordModelKit", path: "../../Core/Models/WordModelKit"),
        .project(target: "LearningKit", path: "../../Core/Services/LearningKit"),
        .project(target: "SpeechKit", path: "../../Core/Services/SpeechKit"),
        .project(target: "ComponentKit", path: "../../Core/UI/ComponentKit"),
        .external(name: "SQLiteData"),
        .external(name: "FactoryKit"),
        .external(name: "SwiftMacros", condition: .when([.ios])),
    ],
    mainActorByDefault: true,
    buildableFolders: ["Sources", "Resources"],
    hasTests: true,
    testDependencies: [.external(name: "CustomDump")],
)
