import ProjectDescription
import ProjectDescriptionHelpers

let project = moduleProject(
    name: "DueForecastKit",
    destinations: allDestinations,
    dependencies: [],
    hasTests: true,
    testDependencies: [
        .external(name: "CustomDump")
    ],
)
