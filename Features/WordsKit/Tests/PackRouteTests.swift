import CustomDump
import Foundation
import Testing
@testable import WordsKit

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct PackRouteTests {
    @Test
    func `detail and study have the same parent`() {
        let id = UUID()
        expectNoDifference(PackDestination.pack(id).path, [.pack(id)])
        expectNoDifference(PackDestination.study(id).path, [.pack(id), .study(id)])
    }
}
