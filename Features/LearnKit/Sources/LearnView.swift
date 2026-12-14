import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

public struct LearnView<SummaryAccessory: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = LearnModel()

    @FetchAll(WordPack.order { $0.title }) private var packs: [WordPack]

    private enum Reveal {
        case answer
        case translation
    }

    @State private var reveals = [Word.ID: Reveal]()

    /// The Mac's keys and buttons answer through this; nothing sets it on iOS.
    @State private var command: CardSwipeCommand?

    /// Set once a round has been played: the next round's cards deal in, the first round's are simply there.
    @State private var dealsIn = false

    private let summaryAccessory: () -> SummaryAccessory

    public init(packID: UUID, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self._model = State(initialValue: LearnModel(packID: packID))
        self.summaryAccessory = summaryAccessory
        #if os(iOS)
        self.onOpenSettings = { }
        #endif
    }

    #if os(iOS)
    private let onOpenSettings: () -> Void

    public init(onOpenSettings: @escaping () -> Void, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self.onOpenSettings = onOpenSettings
        self.summaryAccessory = summaryAccessory
    }

    public var body: some View {
        if self.model.packID != nil {
            VStack(spacing: 0) { self.content }
                .animation(.smooth(duration: 0.3), value: self.isSummary)
                .task { await self.model.load() }
                .errorAlert(self.$model.error)
        } else {
            NavigationStack {
                self.practice
                    .inlineNavigationTitle()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(LearnKitStrings.Learn.settings, systemImage: "gear", action: self.onOpenSettings)
                        }
                    }
            }
        }
    }
    #else
    public init(@ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self.summaryAccessory = summaryAccessory
    }

    public var body: some View {
        self.practice
    }
    #endif

    private struct Scope: Equatable {
        let language: String?
        let showPackWords: Bool?
        let selection: Set<UUID>
    }

    private var practice: some View {
        let language = self.settings?.selectedLanguage.id
        let packs = self.packs.filter { $0.learn == language }
        let scope = Scope(language: language, showPackWords: self.settings?.showPackWords, selection: self.model.selection)
        return VStack(spacing: 0) { self.content }
            .animation(.smooth(duration: 0.3), value: self.isSummary)
            .toolbar {
                if self.model.packID == nil {
                    PracticeMenu(packs: packs, selection: self.$model.selection)
                }
            }
            .onChange(of: packs.map(\.id), initial: true) {
                self.model.selection.formIntersection(packs.map(\.id))
            }
            .task(id: scope) { await self.model.load() }
            .errorAlert(self.$model.error)
    }

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()
                .frame(maxHeight: .infinity)

        case .caughtUp(let stats):
            CaughtUpView(stats: stats)

        case .session(let session):
            CardSwipeView(items: session.words) { word, progress, direction in
                let isReversed = session.reversedIDs.contains(word.id)
                FlashcardView(
                    front: isReversed ? word.translation : word.term,
                    back: isReversed ? word.term : word.translation,
                    tint: session.tints[word.id] ?? CardTint(id: word.id),
                    example: self.example(for: word, in: session),
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.reveals[word.id] != nil,
                ) {
                    self.advance(word, in: session)
                }
                .contextMenu {
                    if session.examples[word.id] != nil {
                        Button(LearnKitStrings.Learn.removeExample, systemImage: "text.quote") {
                            self.model.removeExample(for: word)
                        }
                    }
                    Button(LearnKitStrings.Learn.archive, systemImage: "archivebox") {
                        Task {
                            await self.model.remove(word, deleting: false)
                        }
                    }
                    Button(LearnKitStrings.Learn.delete, systemImage: "trash", role: .destructive) {
                        Task {
                            await self.model.remove(word, deleting: true)
                        }
                    }
                }
            }
            .commanded(by: self.command)
            .dealingIn(self.dealsIn)
            .onTap { word in
                self.advance(word, in: session)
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
            #if os(macOS)
            // A card, not a wall: the window can be any size.
            .frame(maxHeight: 520)
            .frame(maxHeight: .infinity)
            #endif
            .padding(.bottom, 20)
            .onChange(of: session.id, initial: true) {
                self.reveals = [:]
            }
            .id(session.id)
            .transition(.identity)

            #if os(macOS)
            PracticeControls { action in
                self.command = CardSwipeCommand(action)
            }
            .padding(.bottom, 24)
            #endif

        case .summary(let summary):
            LearnSessionSummaryView(summary: summary, isPack: self.model.packID != nil) {
                self.dealsIn = true
                Task {
                    await self.model.load()
                }
            } accessory: {
                self.summaryAccessory()
            }
            .transition(.blurReplace)
        }
    }

    /// Drives the fade between a round and its summary.
    private var isSummary: Bool {
        if case .summary = self.model.phase {
            return true
        }

        return false
    }

    private func example(for word: Word, in session: LearnModel.Session) -> FlashcardExample? {
        var example = session.examples[word.id]
        example?.revealed = self.reveals[word.id] == .translation
        return example
    }

    private func advance(_ word: Word, in session: LearnModel.Session) {
        Haptics.selection()
        switch self.reveals[word.id] {
        case nil:
            self.reveals[word.id] = .answer
        case .answer where session.examples[word.id]?.translation != nil:
            self.reveals[word.id] = .translation
        default:
            self.reveals[word.id] = nil
        }
    }

}

private struct CaughtUpView: View {

    let stats: LearningStats

    private static var emptyDescription: String {
        #if os(iOS)
        LearnKitStrings.Learn.Empty.description
        #else
        LearnKitStrings.Learn.Empty.macDescription
        #endif
    }

    var body: some View {
        if self.stats.wordCount == 0 {
            ContentUnavailableView(
                LearnKitStrings.Learn.Empty.title,
                systemImage: "doc.append",
                description: Text(Self.emptyDescription),
            )
        } else {
            ContentUnavailableView {
                Label(LearnKitStrings.Learn.CaughtUp.title, systemImage: "checkmark.seal")
            } description: {
                if let next = self.stats.nextReviewAt {
                    Text(LearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                }
            }
        }
    }

}
