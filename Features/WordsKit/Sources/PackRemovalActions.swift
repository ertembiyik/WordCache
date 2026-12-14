import SwiftUI

struct PackRemovalActions: View {
    let remove: (Bool) -> Void

    var body: some View {
        Button(WordsKitStrings.Packs.keep) { self.remove(false) }
        Button(WordsKitStrings.Packs.deleteWords, role: .destructive) { self.remove(true) }
    }
}
