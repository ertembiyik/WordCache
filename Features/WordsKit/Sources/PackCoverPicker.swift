import ComponentKit
import SwiftUI
import WordModelKit

struct PackCoverPicker: View {
    @Environment(\.self) private var environment
    @Binding var color: WordPack.Tint
    @Binding var icon: WordPack.Icon

    private let presets = Array(WordPack.Tint.presets.dropLast())

    private var selectionColor: Color {
        if case .rgb = self.color {
            return .primary
        }
        return self.color.swatch
    }

    var body: some View {
        VStack(spacing: 12) {
            PackCover(starterKey: nil, title: "", color: self.color, icon: self.icon)
                .frame(width: 100)
            self.grid {
                self.choices(self.presets, selection: self.$color) { tint in
                    tint.swatch.clipShape(.circle).frame(width: 30, height: 30).accessibilityElement()
                        .accessibilityLabel(tint.name)
                }
                ColorPicker(WordsKitStrings.Cover.custom, selection: self.customColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 44, height: 44)
                    .overlay {
                        if !self.presets.contains(self.color) {
                            Circle().strokeBorder(self.selectionColor, lineWidth: 2).padding(2)
                                .allowsHitTesting(false)
                        }
                    }
            }
            self.grid {
                self.choices(WordPack.Icon.allCases, selection: self.$icon) { icon in
                    Image(systemName: icon.rawValue).font(.title3)
                        .foregroundStyle(icon == self.icon ? self.selectionColor : Color.secondary)
                }
            }
        }.padding(.vertical, 6)
    }

    var customColor: Binding<Color> {
        Binding {
            self.color.swatch
        } set: { color in
            let resolved = color.resolve(in: self.environment)
            func byte(_ channel: Float) -> UInt8 {
                UInt8((min(max(channel, 0), 1) * 255).rounded())
            }
            self.color = .rgb(byte(resolved.red), byte(resolved.green), byte(resolved.blue))
        }
    }

    private func grid(@ViewBuilder content: @escaping () -> some View) -> some View {
        ViewThatFits(in: .horizontal) {
            LazyVGrid(columns: Array(repeating: .init(.fixed(44), spacing: 0), count: 8), spacing: 2, content: content)
            LazyVGrid(columns: Array(repeating: .init(.fixed(44), spacing: 0), count: 4), spacing: 2, content: content)
        }
    }

    private func choices<Value: Hashable>(_ values: [Value],
                                          selection: Binding<Value>,
                                          @ViewBuilder label: @escaping (Value) -> some View) -> some View {
        ForEach(values, id: \.self) { value in
            let selected = selection.wrappedValue == value
            Button {
                selection.wrappedValue = value
                Haptics.selection()
            } label: {
                label(value).frame(width: 44, height: 44)
                    .overlay {
                        if selected {
                            Circle().strokeBorder(self.selectionColor, lineWidth: 2).padding(2)
                        }
                    }.contentShape(.rect)
            }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
}
