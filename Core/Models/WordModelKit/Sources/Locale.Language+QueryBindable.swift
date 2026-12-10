public import Foundation
public import SQLiteData

extension Locale.Language: @retroactive QueryBindable {

    public var queryBinding: QueryBinding {
        .text(self.id)
    }

    public init(decoder: inout some QueryDecoder) throws {
        self.init(identifier: try String(decoder: &decoder))
    }

}
