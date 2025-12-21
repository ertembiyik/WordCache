import SQLiteData
import Foundation
import FactoryKit

extension Container {

    var database: Factory<any DatabaseWriter> {
        self {
            do {
                return try WordCacheDatabase.create()
            } catch {
                fatalError("Failed to prepare SQLiteData dependencies: \(error)")
            }
        }.singleton
    }

}
