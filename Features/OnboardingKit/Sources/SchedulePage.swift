import ComponentKit
import SwiftUI
import WordModelKit

/// When the word comes back, one row per review, the last one mastered; the rows arrive one after another.
struct SchedulePage: View {

    let dates: [Date]

    let onFinish: () -> Void

    @State private var shownCount = 0

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Schedule.title,
            subtitle: OnboardingKitStrings.Onboarding.Schedule.subtitle,
        ) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(self.dates.enumerated()), id: \.offset) { index, date in
                        let isMastered = index == self.dates.count - 1
                        VStack(spacing: 0) {
                            HStack(spacing: 14) {
                                StageIcon(
                                    stage: isMastered ? .mastered : .learning,
                                    progress: Double(index + 1) / Double(self.dates.count),
                                )
                                .accessibilityHidden(true)

                                Text(self.title(for: date))
                                    .font(.system(.body, design: .rounded, weight: .semibold))

                                Spacer(minLength: 12)

                                if isMastered {
                                    Text(Stage.mastered.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Stage.mastered.color)
                                }
                            }
                            .padding(.vertical, 14)

                            DashedDivider()
                        }
                        .opacity(index < self.shownCount ? 1 : 0)
                        .offset(y: index < self.shownCount ? 0 : 8)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        } footer: {
            Button(OnboardingKitStrings.Onboarding.start, action: self.onFinish)
                .buttonStyle(.primary)
        }
        .task {
            for count in 1...max(self.dates.count, 1) {
                try? await Task.sleep(for: .milliseconds(count == 1 ? 350 : 140))
                withAnimation(.smooth(duration: 0.3)) {
                    self.shownCount = count
                }
            }
        }
    }

    /// "In 10 minutes", "In 3 days".
    private func title(for date: Date) -> String {
        let text = date.formatted(.relative(presentation: .numeric, unitsStyle: .wide))
        return text.prefix(1).localizedUppercase + text.dropFirst()
    }

}
