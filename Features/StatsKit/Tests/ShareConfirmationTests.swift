import Testing
@testable import StatsKit

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ShareConfirmationTests {

    @Test
    func `A second tap keeps the tick for its own time`() async {
        let (waits, waiting) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        var iterator = waits.makeAsyncIterator()
        let confirmation = ShareConfirmation {
            await withCheckedContinuation { _ = waiting.yield($0) }
        }
        confirmation.show(.saved)
        let first = confirmation.clearing
        let firstWait = await iterator.next()
        confirmation.show(.saved)
        let secondWait = await iterator.next()

        firstWait?.resume()
        await first?.value
        #expect(confirmation.action == .saved)

        secondWait?.resume()
        await confirmation.clearing?.value
        #expect(confirmation.action == nil)
    }

}
