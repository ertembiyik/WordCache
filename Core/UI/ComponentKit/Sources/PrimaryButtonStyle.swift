public import SwiftUI

/// The one filled capsule button: glass tinted with the label colour, 52 pt tall (the HIG's large size).
public struct PrimaryButtonStyle: ButtonStyle {

    @Environment(\.colorScheme) private var colorScheme

    @Environment(\.isEnabled) private var isEnabled

    public init() { }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded, weight: .semibold))
            .foregroundStyle(Color(uiColor: .systemBackground))
            .frame(maxWidth: .infinity, minHeight: 52)
            .glassEffect(.regular.tint(self.tint).interactive(), in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.16, bounce: 0), value: configuration.isPressed)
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
