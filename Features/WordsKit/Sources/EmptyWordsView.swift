import ComponentKit
import SwiftUI
import WordModelKit

/// What the list says when the filter has no words: `nil` is All. Where adding a word is the answer (All and New),
/// a hand-drawn arrow points at the + button.
struct EmptyWordsView: View {

    let stage: Stage?

    @State private var isArrowDrawn = false

    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// The + sits at the bottom trailing corner, as on iPhone. A regular-width iPad puts the tab bar at the top, and a Mac
    /// has the + in its toolbar, where the arrow has nothing to point at.
    private var isAddButtonAtBottom: Bool {
        #if os(iOS)
        self.verticalSizeClass == .compact || self.horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    var body: some View {
        PlaceholderView(image: self.image, title: self.title, description: self.description)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                if self.stage == nil || self.stage == .new, self.isAddButtonAtBottom {
                    HandDrawnArrow()
                        .trim(from: 0, to: self.isArrowDrawn ? 1 : 0)
                        .stroke(.secondary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .frame(width: 150, height: 132)
                        // Puts the tip over the centre of the + button.
                        .padding(.trailing, 50)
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
            #if os(iOS)
            WordsKitStrings.Words.Empty.description
            #else
            WordsKitStrings.Words.Empty.macDescription
            #endif

        case .new:
            WordsKitStrings.Words.Empty.New.description

        case .learning:
            WordsKitStrings.Words.Empty.Learning.description

        case .mastered:
            WordsKitStrings.Words.Empty.Mastered.description
        }
    }

    private var image: Image {
        switch self.stage {
        case nil:
            WordsKitAsset.emptyAll.swiftUIImage
        case .new:
            WordsKitAsset.emptyNew.swiftUIImage
        case .learning:
            WordsKitAsset.emptyLearning.swiftUIImage
        case .mastered:
            WordsKitAsset.emptyMastered.swiftUIImage
        }
    }

}

/// Traced from a pencil drawing: a shallow arc from the top left down to the right, then a hooked head drawn in one
/// stroke. Right to left it mirrors, as shapes do.
nonisolated private struct HandDrawnArrow: Shape {

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
        }
        return Path { path in
            path.move(to: point(0, 0))
            path.addCurve(to: point(0.876, 0.741), control1: point(0.315, 0.037), control2: point(0.815, 0.432))
            path.move(to: point(0.946, 0.635))
            path.addQuadCurve(to: point(0.985, 0.97), control: point(0.975, 0.8))
            path.addQuadCurve(to: point(0.93, 0.985), control: point(0.99, 1.01))
            path.addQuadCurve(to: point(0.772, 0.812), control: point(0.86, 0.93))
        }
    }

}
