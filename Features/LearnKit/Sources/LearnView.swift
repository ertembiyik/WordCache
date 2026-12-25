import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

public struct LearnView<SummaryAccessory: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = PracticeModel.app()

    @FetchAll(WordPack.order { $0.title }) private var packs: [WordPack]

    @FetchAll private var examples: [WordExample]
    @State private var flipped = Set<Word.ID>()

    /// The Mac's keys and buttons answer through this; nothing sets it on iOS.
    @State private var command: CardSwipeCommand?

    /// Set once a round has been played: the next round's cards deal in, the first round's are simply there.
    @State private var dealsIn = false

    private let summaryAccessory: () -> SummaryAccessory

    public init(packID: UUID, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self._model = State(initialValue: PracticeModel.app(packID: packID))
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
            self.practice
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
        let selection: Set<UUID>
        let request: Int
    }

    private var practice: some View {
        let language = self.settings?.selectedLanguage.id
        let packs = self.packs.filter { Locale.Language(identifier: $0.learn).id == language }
        let scope = Scope(
            language: self.model.packID == nil ? language : nil,
            selection: self.model.selection,
            request: self.model.roundRequest,
        )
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
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .session(let session):
            let tints = CardTint.spread(over: session.words.map(\.id))
            CardSwipeView(items: session.words) { word, progress, direction in
                let isReversed = session.reversedIDs.contains(word.id)
                FlashcardView(
                    front: isReversed ? word.translation : word.term,
                    back: isReversed ? word.term : word.translation,
                    tint: tints[word.id] ?? CardTint(id: word.id),
                    example: session.flashcardExample(for: word),
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.flipped.contains(word.id),
                ) {
                    self.flip(word)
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
                self.flip(word)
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
                self.flipped.removeAll()
            }
            .onChange(of: session.answered, initial: true) {
                self.model.prioritizeExamples()
            }
            .task(id: session.id) {
                do {
                    let ids = session.words.map(\.id)
                    try await self.$examples.load(WordExample.where { $0.wordID.in(ids) })
                    self.model.refreshExamples(self.examples, round: session.id)
                } catch {
                    if !Task.isCancelled {
                        self.model.error = error
                    }
                }
            }
            .onChange(of: self.examples) {
                self.model.refreshExamples(self.examples, round: session.id)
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
                self.model.startRound()
            } accessory: {
                self.summaryAccessory()
            }
            .transition(.blurReplace)

        case .failed:
            LoadFailedView {
                self.model.startRound()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Drives the fade between a round and its summary.
    private var isSummary: Bool {
        if case .summary = self.model.phase {
            return true
        }

        return false
    }

    private func flip(_ word: Word) {
        Haptics.selection()
        self.flipped.formSymmetricDifference([word.id])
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
            PlaceholderView(.add, title: LearnKitStrings.Learn.Empty.title, description: Self.emptyDescription)
        } else {
            PlaceholderView(
                .caughtUp,
                title: LearnKitStrings.Learn.CaughtUp.title,
                description: self.stats.nextReviewAt.map {
                    LearnKitStrings.Learn.nextReview($0.formatted(.relative(presentation: .named)))
                },
            )
        }
    }

}
