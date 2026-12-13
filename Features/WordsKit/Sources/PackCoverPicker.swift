import ComponentKit
import SwiftUI
import WordModelKit

struct PackCoverPicker: View {
    @Environment(\.self) private var environment
    @Binding var color: WordPack.Tint
    @Binding var icon: WordPack.Icon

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
            self.choices(WordPack.Tint.presets, selection: self.$color) { tint in
                tint.swatch.clipShape(.circle).frame(width: 30, height: 30).accessibilityElement()
                    .accessibilityLabel(tint.name)
            }
            self.choices(WordPack.Icon.allCases, selection: self.$icon) { icon in
                Image(systemName: icon.rawValue).font(.title3)
                    .foregroundStyle(icon == self.icon ? self.selectionColor : Color.secondary)
            }
            Divider()
            ColorPicker(WordsKitStrings.Cover.custom, selection: self.customColor, supportsOpacity: false)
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

    private func choices<Value: Hashable>(_ values: [Value],
                                          selection: Binding<Value>,
                                          @ViewBuilder label: @escaping (Value) -> some View) -> some View {
        ViewThatFits(in: .horizontal) {
            self.grid(values, selection: selection, columns: 8, label: label)
            self.grid(values, selection: selection, columns: 4, label: label)
        }
    }

    private func grid<Value: Hashable>(_ values: [Value],
                                       selection: Binding<Value>,
                                       columns: Int,
                                       @ViewBuilder label: @escaping (Value) -> some View) -> some View {
        LazyVGrid(columns: Array(repeating: .init(.fixed(44), spacing: 0), count: columns), spacing: 2) {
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
}
