public import SQLiteData

/// Light, dark, or whatever the device is set to.
public enum Appearance: String, QueryBindable, Sendable, CaseIterable {
    case system
    case light
    case dark
}
