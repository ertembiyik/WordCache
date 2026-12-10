public import Foundation

extension Locale.Language: @retroactive Identifiable {

    public var id: String {
        self.minimalIdentifier
    }

}
