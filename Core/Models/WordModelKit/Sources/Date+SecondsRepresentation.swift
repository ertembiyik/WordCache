public import Foundation
public import SQLiteData

extension Date {

    /// A date stored as REAL seconds since 1970, as WordCache has always stored them (SQLiteData's `UnixTimeRepresentation` reads only integers).
    public struct SecondsRepresentation: QueryRepresentable, QueryBindable, QueryDecodable, SQLiteType {

        public static var typeAffinity: SQLiteTypeAffinity {
            Double.typeAffinity
        }

        public var queryOutput: Date

        public init(queryOutput: Date) {
            self.queryOutput = queryOutput
        }

        public init(decoder: inout some QueryDecoder) throws {
            self.init(queryOutput: Date(timeIntervalSince1970: try Double(decoder: &decoder)))
        }

        public var queryBinding: QueryBinding {
            .double(self.queryOutput.timeIntervalSince1970)
        }

    }

}

extension Date? {

    public typealias SecondsRepresentation = Date.SecondsRepresentation?

}
