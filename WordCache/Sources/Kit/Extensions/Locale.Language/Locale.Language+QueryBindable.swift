import Foundation
import SQLiteData

extension Locale.Language: @retroactive QueryBindable {

    public var queryBinding: StructuredQueriesCore.QueryBinding {
        .text(self.id)
    }

    @inlinable
    public init(decoder: inout some StructuredQueriesCore.QueryDecoder) throws {
        self = try Self(identifier: String(decoder: &decoder))
    }

}
