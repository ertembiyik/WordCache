import ComponentKit
import SwiftUI

/// Pick a card design by swiping, then send it: to a story, a message, the clipboard, Photos, or anywhere else.
struct StatsShareView: View {

    private enum Confirmation {
        case copied
        case saved
    }

    let cards: [StatsCard]

    @State private var selection: StatsCard.ID?

    @State private var confirmation: Confirmation?

    @State private var message: CardImage?

    @State private var shared: CardImage?

    @State private var error: any Error?

    @Environment(\.dismiss) private var dismiss

    @Environment(\.locale) private var locale

    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: self.$selection) {
                    ForEach(self.cards) { card in
                        CardPreview(card: card)
                            .padding(.horizontal, 28)
                            .padding(.top, 8)
                            .padding(.bottom, 44)
                            .tag(Optional(card.id))
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                self.actions
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
            }
            .navigationTitle(StatsKitStrings.Statistics.Share.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) {
                        self.dismiss()
                    }
                }
            }
            .sheet(item: self.$message) { image in
                MessageComposer(image: image)
                    .ignoresSafeArea()
            }
            .sheet(item: self.$shared) { image in
                ActivitySheet(image: image)
                    .presentationDetents([.medium, .large])
            }
            .errorAlert(self.$error)
        }
        .preferredColorScheme(.dark)
    }

    private var actions: some View {
        HStack(alignment: .top, spacing: 0) {
            if InstagramStory.isAvailable {
                ShareActionButton(title: StatsKitStrings.Statistics.Share.story, systemImage: "camera.circle") {
                    self.withImage(InstagramStory.share)
                }
            }
            if MessageComposer.isAvailable {
                ShareActionButton(
                    title: StatsKitStrings.Statistics.Share.message,
                    systemImage: "message.fill",
                    // The greens of the Messages icon.
                    colors: [Color(red: 0.37, green: 0.96, blue: 0.4), Color(red: 0.04, green: 0.74, blue: 0.16)],
                ) {
                    self.withImage { self.message = $0 }
                }
            }
            ShareActionButton(
                title: self.confirmation == .copied
                    ? StatsKitStrings.Statistics.Share.copied
                    : StatsKitStrings.Statistics.Share.copy,
                systemImage: self.confirmation == .copied ? "checkmark" : "doc.on.doc",
            ) {
                self.withImage { image in
                    UIPasteboard.general.setData(image.png, forPasteboardType: "public.png")
                    self.confirm(.copied)
                }
            }
            ShareActionButton(
                title: self.confirmation == .saved
                    ? StatsKitStrings.Statistics.Share.saved
                    : StatsKitStrings.Statistics.Share.save,
                systemImage: self.confirmation == .saved ? "checkmark" : "square.and.arrow.down",
            ) {
                self.withImage { image in
                    Task {
                        do {
                            try await PhotoSaver.save(image.png)
                            self.confirm(.saved)
                        } catch {
                            self.error = error
                        }
                    }
                }
            }
            ShareActionButton(title: StatsKitStrings.Statistics.Share.more, systemImage: "square.and.arrow.up") {
                self.withImage { self.shared = $0 }
            }
        }
    }

    /// Renders the card on show at three times its design size, 1080 by 1920.
    private func withImage(_ action: (CardImage) -> Void) {
        guard let card = self.cards.first(where: { $0.id == self.selection }) ?? self.cards.first else {
            return
        }

        let content = StatsCardView(card: card)
            .environment(\.locale, self.locale)
            .environment(\.layoutDirection, self.layoutDirection)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        guard let png = renderer.uiImage?.pngData() else {
            return
        }

        action(CardImage(png: png))
    }

    private func confirm(_ confirmation: Confirmation) {
        Haptics.success()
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

/// The card scaled to fit the page, with the corners of something you could hold.
private struct CardPreview: View {

    let card: StatsCard

    var body: some View {
        GeometryReader { proxy in
            let size = StatsCardView.size
            let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
            StatsCardView(card: self.card)
                .clipShape(.rect(cornerRadius: 30))
                .scaleEffect(scale)
                .frame(width: size.width * scale, height: size.height * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }

}
