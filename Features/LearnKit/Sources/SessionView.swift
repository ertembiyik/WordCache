import ComponentKit
import SwiftUI
import WordModelKit

struct SessionView: View {

    let session: LearnModel.Session

    let speaksAutomatically: Bool

    let model: LearnModel

    @State private var popTrigger: CardSwipeView<Word, FlashcardView>.CardSwipeDirection?

    @State private var topWord: Word?

    var body: some View {
        VStack(spacing: 16) {
            SessionProgress(answered: self.session.answered, total: self.session.words.count)
                .padding(.horizontal, 20)

            CardSwipeView(
                items: self.session.words,
                selectedItem: self.$topWord,
                popTrigger: self.$popTrigger,
            ) { word, progress, direction in
                FlashcardView(word: word, dragProgress: progress, dragDirection: direction) {
                    self.model.pronounce(word, isAutomatic: false)
                }
            }
            .onSwipeEnd { word, direction in
                self.model.grade(word, direction == .right ? .remembered : .forgot)
            }
            .onThresholdPassed {
                Haptics.selection()
            }
            .onNoMoreCardsLeft {
                Task {
                    await self.model.finish()
                }
            }
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity)

            HStack(spacing: 48) {
                GradeButton(grade: .forgot) {
                    self.popTrigger = .left
                }
                GradeButton(grade: .remembered) {
                    self.popTrigger = .right
                }
            }
            .padding(.bottom, 20)
        }
        .onChange(of: self.topWord, initial: true) { _, word in
            guard self.speaksAutomatically, let word else {
                return
            }

            self.model.pronounce(word, isAutomatic: true)
        }
    }

}

private struct SessionProgress: View {

    let answered: Int

    let total: Int

    var body: some View {
        HStack(spacing: 12) {
            ProgressView(value: Double(self.answered), total: Double(max(self.total, 1)))
                .tint(.primary)
            Text(LearnKitStrings.Learn.progress(min(self.answered + 1, self.total), self.total))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
        }
        .animation(.default, value: self.answered)
    }

}

private struct GradeButton: View {

    let grade: Grade

    let action: () -> Void

    var body: some View {
        Button(action: self.action) {
            Image(systemName: self.grade == .remembered ? "checkmark" : "xmark")
                .font(.title2.weight(.bold))
                .frame(width: 64, height: 64)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .tint(self.grade.color)
        .accessibilityLabel(self.grade.title)
    }

}

extension Grade {

    var title: String {
        switch self {
        case .remembered:
            LearnKitStrings.Learn.know
        case .forgot:
            LearnKitStrings.Learn.stillLearning
        }
    }

    var color: Color {
        switch self {
        case .remembered:
            .green
        case .forgot:
            .orange
        }
    }

}
