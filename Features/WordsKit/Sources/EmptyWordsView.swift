import ComponentKit
import SwiftUI
import WordModelKit

/// What the list says when the filter has no words: `nil` is All. Where adding a word is the answer (All and New),
/// a hand-drawn arrow points at the + button.
struct EmptyWordsView: View {

    let stage: Stage?

    @State private var isArrowDrawn = false

    var body: some View {
        ContentUnavailableView(self.title, systemImage: self.systemImage, description: Text(self.description))
            .overlay(alignment: .bottomTrailing) {
                if self.stage == nil || self.stage == .new {
                    HandDrawnArrow()
                        .trim(from: 0, to: self.isArrowDrawn ? 1 : 0)
                        .stroke(.secondary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .frame(width: 120, height: 150)
                        .padding(.trailing, 36)
                        .padding(.bottom, 12)
                        .accessibilityHidden(true)
                        .onAppear {
                            withAnimation(.easeOut(duration: 0.7).delay(0.3)) {
                                self.isArrowDrawn = true
                            }
                        }
                }
            }
    }

    private var title: String {
        switch self.stage {
        case nil:
            WordsKitStrings.Words.Empty.title
        case .new:
            WordsKitStrings.Words.Empty.New.title
        case .learning:
            WordsKitStrings.Words.Empty.Learning.title
        case .mastered:
            WordsKitStrings.Words.Empty.Mastered.title
        }
    }

    private var description: String {
        switch self.stage {
        case nil:
            WordsKitStrings.Words.Empty.description
        case .new:
            WordsKitStrings.Words.Empty.New.description
        case .learning:
            WordsKitStrings.Words.Empty.Learning.description
        case .mastered:
            WordsKitStrings.Words.Empty.Mastered.description
        }
    }

    private var systemImage: String {
        switch self.stage {
        case nil:
            "doc.append"
        case .new:
            "circle.dashed"
        case .learning:
            "circle.lefthalf.filled"
        case .mastered:
            "checkmark.circle"
        }
    }

}

/// A loose swoosh from the top left to the bottom right, then the two strokes of its head.
nonisolated private struct HandDrawnArrow: Shape {

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
        }
        return Path { path in
            path.move(to: point(0.08, 0.04))
            path.addCurve(to: point(0.86, 0.94), control1: point(-0.04, 0.62), control2: point(0.62, 0.46))
            path.move(to: point(0.56, 0.9))
            path.addQuadCurve(to: point(0.86, 0.94), control: point(0.72, 0.95))
            path.addQuadCurve(to: point(0.9, 0.66), control: point(0.92, 0.8))
        }
    }

}
