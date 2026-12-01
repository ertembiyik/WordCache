import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

/// After a round: what stuck, what needs another look, the streak, and once, an offer of reminders.
struct SummaryView: View {

    let summary: LearnModel.Summary

    let model: LearnModel

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Text(LearnKitStrings.Learn.Summary.score(
                        self.summary.remembered.count,
                        self.summary.remembered.count + self.summary.forgotten.count,
                    ))
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    if self.summary.stats.streakDays > 0 {
                        Label(LearnKitStrings.Learn.streak(self.summary.stats.streakDays), systemImage: "flame.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)
                    }
                    if let next = self.summary.stats.nextReviewAt {
                        Text(LearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            if self.summary.offersReminders {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(LearnKitStrings.Learn.ReminderOffer.title, systemImage: "bell.badge.fill")
                            .font(.headline)
                        Text(LearnKitStrings.Learn.ReminderOffer.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        HStack {
                            Button(LearnKitStrings.Learn.ReminderOffer.accept) {
                                Task {
                                    await self.model.turnOnReminders()
                                }
                            }
                            .buttonStyle(.glassProminent)
                            Button(LearnKitStrings.Learn.ReminderOffer.decline) {
                                self.model.dismissReminderOffer()
                            }
                            .buttonStyle(.glass)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            WordSection(title: LearnKitStrings.Learn.Summary.needsReview, words: self.summary.forgotten, model: self.model)
            WordSection(title: LearnKitStrings.Learn.Summary.gotIt, words: self.summary.remembered, model: self.model)
        }
        .safeAreaInset(edge: .bottom) {
            Button(self.summary.forgotten.isEmpty
                ? LearnKitStrings.Learn.Summary.done
                : LearnKitStrings.Learn.Summary
                    .reviewAgain) {
                Task {
                    await self.model.reviewForgottenAgain()
                }
            }
            .buttonStyle(.primary)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    private struct WordSection: View {

        let title: String

        let words: [Word]

        let model: LearnModel

        var body: some View {
            if !self.words.isEmpty {
                Section(self.title) {
                    ForEach(self.words) { word in
                        Button {
                            self.model.pronounce(word, isAutomatic: false)
                        } label: {
                            LabeledContent {
                                Image(systemName: "speaker.wave.2")
                            } label: {
                                Text(word.term)
                                    .font(.system(.body, design: .rounded, weight: .semibold))
                                Text(word.translation)
                            }
                        }
                        .tint(.primary)
                    }
                }
            }
        }

    }

}
