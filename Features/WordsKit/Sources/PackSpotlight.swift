import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct PackSpotlight: View {
    let pack: StarterPack

    var body: some View {
        let cover = self.pack.cover
        let color = cover.tint.swatch
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                LinearGradient(colors: [color.opacity(0.55), color], startPoint: .topLeading, endPoint: .bottomTrailing)
                ForEach(0..<3) { index in
                    Circle().stroke(.white.opacity(0.18), lineWidth: 2)
                        .frame(width: CGFloat(116 + 52 * index))
                }
                Image(systemName: self.pack.artwork ?? self.pack.document.icon?.rawValue ?? self.pack.topic.symbol)
                    .font(.system(size: 74, weight: .bold))
                    .foregroundStyle(.white.gradient)
                    .rotationEffect(.degrees(-12))
                    .shadow(color: .black.opacity(0.2), radius: 7, y: 6)
            }.frame(height: 142).clipped().accessibilityHidden(true)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(self.pack.document.title).font(.headline)
                    Text(StarterPack.Level.description(key: self.pack.id, count: self.pack.document.cards.count))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            }.padding(14)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(color.opacity(0.11))
        .clipShape(.rect(cornerRadius: 22))
        .contentShape(.rect(cornerRadius: 22))
    }
}
