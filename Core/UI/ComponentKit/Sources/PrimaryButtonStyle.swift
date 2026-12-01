public import SwiftUI

/// The one filled capsule button: glass tinted with the label colour.
public struct PrimaryButtonStyle: ButtonStyle {

    @Environment(\.colorScheme) private var colorScheme

    @Environment(\.isEnabled) private var isEnabled

    public init() { }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded, weight: .semibold))
            .foregroundStyle(Color(uiColor: .systemBackground))
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .glassEffect(.regular.tint(self.tint).interactive(), in: .capsule)
            .contentShape(.capsule)
    }

    private var tint: Color {
        guard self.isEnabled else {
            return .gray
        }

        return self.colorScheme == .dark ? .white : .black
    }

}

extension ButtonStyle where Self == PrimaryButtonStyle {

    public static var primary: PrimaryButtonStyle {
        PrimaryButtonStyle()
    }

}
