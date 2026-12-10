import Foundation

/// A rendered card, ready to hand to another app.
struct CardImage: Identifiable {

    let id = UUID()

    let png: Data

}
