import Foundation
import WidgetKit

struct DueWordsEntry: TimelineEntry {

    let date: Date

    /// `nil` until the Watch app has run once.
    let count: Int?

    /// When the next word comes due, while none waits.
    var nextReviewAt: Date?

}
