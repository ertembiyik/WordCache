import Dependencies
public import FactoryKit
public import SQLiteData

extension Container {

    /// The one database, owned by SQLiteData's `defaultDatabase` (`bootstrapDatabase()`); the only `@Dependency` bridge into FactoryKit.
    public var database: Factory<any DatabaseWriter> {
        self {
            @Dependency(\.defaultDatabase) var database
            return database
        }
    }

}
