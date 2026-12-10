import ComponentKit
import SwiftUI
import WordModelKit

/// Starter words as rows of the Words tab; a tap saves the word and moves on.
struct PickPage: View {

    let starters: [StarterWord]

    let onPick: (StarterWord) -> Void

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Pick.title,
            subtitle: OnboardingKitStrings.Onboarding.Pick.subtitle,
        ) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(self.starters) { starter in
                        Button {
                            self.onPick(starter)
                        } label: {
                            HStack(spacing: 14) {
                                StageIcon(stage: .new)
                                    .accessibilityHidden(true)

                                Text(starter.term)
                                    .font(.system(.title3, design: .rounded, weight: .semibold))

                                Spacer(minLength: 12)

                                Image(systemName: "plus")
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 16)
                            .contentShape(.rect)
                        }
                        .buttonStyle(PressedRowStyle())

                        DashedDivider()
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        } footer: {
            EmptyView()
        }
    }

}

private struct PressedRowStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.5 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }

}
