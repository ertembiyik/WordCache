import ComponentKit
import SwiftUI

struct WelcomePage: View {

    let onContinue: () -> Void

    @State private var shownCount = 0

    var body: some View {
        OnboardingPage(title: OnboardingKitStrings.Onboarding.Welcome.title) {
            VStack(alignment: .leading, spacing: 28) {
                self.row(
                    OnboardingKitStrings.Onboarding.Welcome.Save.title,
                    OnboardingKitStrings.Onboarding.Welcome.Save.description,
                    tile: "plus",
                    color: .systemBlue,
                )
                .staggered(0, shownCount: self.shownCount)
                self.row(
                    OnboardingKitStrings.Onboarding.Welcome.Practice.title,
                    OnboardingKitStrings.Onboarding.Welcome.Practice.description,
                    tile: "rectangle.stack.fill",
                    color: .systemOrange,
                )
                .staggered(1, shownCount: self.shownCount)
                self.row(
                    OnboardingKitStrings.Onboarding.Welcome.ComeBack.title,
                    OnboardingKitStrings.Onboarding.Welcome.ComeBack.description,
                    tile: "clock.arrow.circlepath",
                    color: .systemGreen,
                )
                .staggered(2, shownCount: self.shownCount)
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .readableWidth(alignment: .leading)
        } footer: {
            Button(OnboardingKitStrings.Onboarding.continue, action: self.onContinue)
                .buttonStyle(.primary)
        }
        .staggerTask(count: 3, shownCount: self.$shownCount)
    }

    private func row(_ title: String, _ description: String, tile: String, color: PlatformColor) -> some View {
        HStack(alignment: .top, spacing: 16) {
            SettingsIcon(tile, color: color)
                .scaleEffect(1.3)
                .padding(.top, 6)
                .padding(.leading, 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.headline, design: .rounded))
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

}
