public import FactoryKit
public import SQLiteData

extension Container {

    /// The one database. The app hands the same instance to SQLiteData's `defaultDatabase` for `@FetchAll`.
    public var database: Factory<any DatabaseWriter> {
        self {
            do {
                return try WordDatabase.make()
            } catch {
                fatalError("Couldn't open the database: \(error)")
            }
        }
        .singleton
    }

}
