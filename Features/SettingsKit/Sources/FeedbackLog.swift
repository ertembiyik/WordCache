import Foundation

/// A log read for one feedback email.
struct FeedbackLog: Identifiable {

    let id = UUID()

    let data: Data

}
