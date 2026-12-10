import ComponentKit
import SwiftUI
import WordModelKit

/// A wheel of languages with their flags: the row that stops in the middle is the selection, and rows shrink and
/// fade the further they are from it.
struct LanguageWheel: View {

    let languages: [Locale.Language]

    @Binding var selection: Locale.Language.ID

    @State private var hasOpened = false

    @ScaledMetric(relativeTo: .title2) private var rowHeight: CGFloat = 52

    /// Rows shown above and below the selected one.
    private static let rowsAround: CGFloat = 3

    var body: some View {
        ScrollViewReader { proxy in
            self.wheel(proxy)
                .onAppear {
                    proxy.scrollTo(self.selection, anchor: .center)
                    self.hasOpened = true
                }
        }
    }

    private func wheel(_ proxy: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(self.languages) { language in
                    self.row(language, proxy: proxy)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.vertical, self.rowHeight * Self.rowsAround, for: .scrollContent)
        .scrollIndicators(.hidden)
        .frame(height: self.rowHeight * (Self.rowsAround * 2 + 1))
        .background {
            Capsule()
                .fill(Color(uiColor: .secondarySystemFill))
                .frame(height: self.rowHeight)
                .padding(.horizontal, 24)
        }
        .onScrollGeometryChange(for: Int.self) { geometry in
            // The row in the middle: the margins leave the first row there when the offset is zero.
            Int(((geometry.contentOffset.y + geometry.contentInsets.top) / self.rowHeight).rounded())
        } action: { _, index in
            // Before the wheel has opened on the selection its first row is in the middle; that is not a choice.
            guard self.hasOpened, self.languages.indices.contains(index), self.languages[index].id != self.selection else {
                return
            }

            self.selection = self.languages[index].id
            Haptics.selection()
        }
    }

    private func row(_ language: Locale.Language, proxy: ScrollViewProxy) -> some View {
        Button {
            withAnimation(.snappy) {
                proxy.scrollTo(language.id, anchor: .center)
            }
        } label: {
            HStack(spacing: 10) {
                Text(language.flag)
                Text(Self.name(of: language))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .font(.system(.title2, design: .rounded, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 44)
            .frame(maxWidth: .infinity)
            .frame(height: self.rowHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(language.id == self.selection ? .isSelected : [])
        .visualEffect { [reach = self.rowHeight * (Self.rowsAround + 0.5)] content, proxy in
            // The scroll view's bounds here leave out the margins, so their middle is the wheel's.
            let middle = (proxy.bounds(of: .scrollView(axis: .vertical)) ?? .zero).height / 2
            let distance = min(abs(proxy.frame(in: .scrollView(axis: .vertical)).midY - middle) / reach, 1)
            return content
                .opacity(1 - 0.8 * distance)
                .scaleEffect(1 - 0.3 * distance)
        }
    }

    /// "Russian", "English (United Kingdom)": capitalised, since some languages write their names in lower case.
    private static func name(of language: Locale.Language) -> String {
        let name = language.fullDisplayName
        return name.prefix(1).localizedUppercase + name.dropFirst()
    }

}
