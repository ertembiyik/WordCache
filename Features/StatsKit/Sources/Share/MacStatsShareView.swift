#if os(macOS)
import ComponentKit
import SwiftUI
import UniformTypeIdentifiers

/// Pick a card design, then send it: to the clipboard, a file, or anything the Mac's share menu offers.
struct StatsShareView: View {

    private enum Confirmation {
        case copied
        case saved
    }

    let cards: [StatsCard]

    @State private var selection: StatsCard.ID?

    /// The selected card, rendered when it's picked: the share menu and the save panel need it before they open.
    @State private var image: CardImage?

    @State private var confirmation: Confirmation?

    @State private var isSaving = false

    @State private var error: any Error?

    @Environment(\.dismiss) private var dismiss

    @Environment(\.locale) private var locale

    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal) {
                    HStack(spacing: 16) {
                        ForEach(self.cards) { card in
                            self.choice(card)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .frame(maxHeight: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)

                self.actions
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
            }
            .navigationTitle(StatsKitStrings.Statistics.Share.title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        self.dismiss()
                    }
                }
            }
            .task(id: self.selectedCard) {
                self.image = self.selectedCard.flatMap {
                    CardImage(rendering: $0, locale: self.locale, layoutDirection: self.layoutDirection)
                }
            }
            .fileExporter(
                isPresented: self.$isSaving,
                item: self.image,
                contentTypes: [.png],
                defaultFilename: "WordCache",
            ) { result in
                switch result {
                case .success:
                    self.confirm(.saved)
                case .failure(let error):
                    self.error = error
                }
            }
            .errorAlert(self.$error)
        }
        .frame(minWidth: 480, idealWidth: 560, minHeight: 520, idealHeight: 620)
    }

    private var selectedCard: StatsCard? {
        self.cards.first { $0.id == self.selection } ?? self.cards.first
    }

    private func choice(_ card: StatsCard) -> some View {
        let isSelected = card.id == self.selectedCard?.id
        return Button {
            self.selection = card.id
        } label: {
            CardPreview(card: card)
                .aspectRatio(StatsCardView.size, contentMode: .fit)
                .padding(6)
                .overlay {
                    RoundedRectangle(cornerRadius: 26)
                        .strokeBorder(Color.accentColor, lineWidth: 3)
                        .opacity(isSelected ? 1 : 0)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var actions: some View {
        HStack(alignment: .top, spacing: 0) {
            ShareActionButton(
                title: self.confirmation == .copied
                    ? StatsKitStrings.Statistics.Share.copied
                    : StatsKitStrings.Statistics.Share.copy,
                systemImage: self.confirmation == .copied ? "checkmark" : "doc.on.doc",
            ) {
                guard let image = self.image else {
                    return
                }

                NSPasteboard.general.clearContents()
                NSPasteboard.general.setData(image.png, forType: .png)
                self.confirm(.copied)
            }
            ShareActionButton(
                title: self.confirmation == .saved
                    ? StatsKitStrings.Statistics.Share.saved
                    : StatsKitStrings.Statistics.Share.save,
                systemImage: self.confirmation == .saved ? "checkmark" : "square.and.arrow.down",
            ) {
                self.isSaving = self.image != nil
            }
            if let image = self.image {
                ShareLink(item: image, preview: SharePreview(StatsKitStrings.Statistics.Share.title)) {
                    ShareActionLabel(title: StatsKitStrings.Statistics.Share.more, systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func confirm(_ confirmation: Confirmation) {
        withAnimation(.snappy) {
            self.confirmation = confirmation
        }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.snappy) {
                self.confirmation = nil
            }
        }
    }

}
#endif
