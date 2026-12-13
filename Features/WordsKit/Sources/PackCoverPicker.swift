import ComponentKit
import SwiftUI
import WordModelKit

struct PackCoverPicker: View {
    @Binding var color: WordPack.Tint
    @Binding var icon: WordPack.Icon

    var body: some View {
        VStack(spacing: 12) {
            PackCover(starterKey: nil, title: "", color: self.color, icon: self.icon)
                .frame(width: 100)
            self.choices(WordPack.Tint.allCases, selection: self.$color) { tint in
                tint.swatch.clipShape(.circle).frame(width: 30, height: 30).accessibilityElement()
                    .accessibilityLabel(tint.name)
            }
            self.choices(WordPack.Icon.allCases, selection: self.$icon) { icon in
                Image(systemName: icon.rawValue).font(.title3)
                    .foregroundStyle(icon == self.icon ? self.color.swatch : Color.secondary)
            }
        }.padding(.vertical, 6)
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
                                Circle().strokeBorder(self.color.swatch, lineWidth: 2).padding(2)
                            }
                        }.contentShape(.rect)
                }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}
