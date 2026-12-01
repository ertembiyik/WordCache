import ProjectDescription

/// The Settings bundle's Acknowledgements ship the same languages.
public let appLanguages = ["en", "ru"]

public func projectOptions() -> Project.Options {
    .options(automaticSchemesOptions: .disabled, defaultKnownRegions: appLanguages + ["Base"], developmentRegion: "en")
}

public let resourceSynthesizers = [ResourceSynthesizer].default
