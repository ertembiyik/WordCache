import SwiftUI

/// A page's title in the top leading corner. The system's own title for a page of a vertical tab view sits under the
/// time, on the trailing side.
struct WatchPageTitle: ToolbarContent {

    let title: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Text(self.title)
                .font(.headline)
                .foregroundStyle(.secondary)
                .fixedSize()
                .accessibilityAddTraits(.isHeader)
        }
    }

}
