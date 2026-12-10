import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "TipJarKit",
    destinations: appDestinations,
    dependencies: [
        .external(name: "FactoryKit"),
        .external(name: "RevenueCat"),
    ],
    mainActorByDefault: false,
)
