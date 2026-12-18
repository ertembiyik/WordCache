import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SwiftUI
import WordModelKit

struct WordList<Header: View>: View {
    let words: [Word]
    var packs = [WordPack]()
    var isTranslationHidden = false
    var archived = false
    @Binding var isSelecting: Bool
    @ViewBuilder let header: () -> Header

    @State private var revealedIDs = Set<Word.ID>()
    @State private var selection = Set<Word.ID>()
    #if os(iOS)
    @State private var editMode = EditMode.inactive
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @State private var newPack: PackSeed?
    @State private var assignment: Assignment?
    @State private var confirmingDelete = false
    @State private var error: any Error?
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders

    private struct PackSeed: Identifiable {
        let id = UUID()
        let words: [Word]
    }

    private struct Assignment: Identifiable {
        let id = UUID()
        let words: [Word]
        let packID: UUID?
    }

    private var selectedWords: [Word] {
        guard !self.selection.isEmpty else {
            return []
        }
        return self.words.filter { self.selection.contains($0.id) }
    }

    private var allSelected: Bool {
        !self.words.isEmpty && self.selection.count == self.words.count
    }

    private var selectionTitle: String {
        self.selection.isEmpty
            ? WordsKitStrings.Words.select
            : ComponentKitStrings.Pack.words(self.selection.count)
    }

    #if os(iOS)
    private var usesBottomBar: Bool {
        self.horizontalSizeClass == .compact
    }
    #endif

    var body: some View {
        List(selection: self.$selection) {
            self.header()
                .selectionDisabled()
                .disabled(self.isSelecting)
            ForEach(self.words) { word in
                WordListRow(
                    word: word,
                    selecting: self.isSelecting,
                    isTranslationHidden: self.isTranslationHidden && !self.revealedIDs.contains(word.id),
                    onToggleReveal: {
                        if self.revealedIDs.remove(word.id) == nil {
                            self.revealedIDs.insert(word.id)
                        }
                    },
                    onSelect: { self.startSelection(with: word.id) },
                    onArchive: { self.archive([word.id]) },
                    onDelete: { self.delete([word.id]) },
                    packMenu: { self.packMenu([word]) },
                )
                .tag(word.id)
                #if os(iOS)
                .listRowBackground(self
                    .isSelecting ? (self.archived ? Color.secondarySystemGroupedBackground : Color.clear) : nil)
                #endif
            }
        }
        #if os(iOS)
        .environment(\.editMode, self.$editMode)
        .tabBarHidden(self.isSelecting)
        #endif
        .toolbar {
            if self.isSelecting {
                self.selectionToolbar
            }
        }
        .confirmationDialog(
            WordsKitStrings.Words.deleteSelection,
            isPresented: self.$confirmingDelete,
            titleVisibility: .visible,
        ) {
            Button(WordsKitStrings.Words.delete, role: .destructive) {
                self.delete(self.selectedWords.map(\.id))
            }
            Button(WordsKitStrings.Packs.cancel, role: .cancel) { }
        } message: {
            Text(ComponentKitStrings.Pack.words(self.selection.count))
        }
        .onChange(of: self.isTranslationHidden) { self.revealedIDs.removeAll() }
        .onChange(of: self.words) { _, words in
            guard self.isSelecting else {
                return
            }
            let ids = Set(words.map(\.id))
            let remaining = self.selection.intersection(ids)
            if remaining.isEmpty {
                self.endSelection()
            } else if remaining != self.selection {
                self.selection = remaining
            }
        }
        .onChange(of: self.isSelecting) { _, selecting in
            if !selecting {
                self.selection.removeAll()
                #if os(iOS)
                self.editMode = .inactive
                #endif
            }
        }
        #if os(iOS)
        .onChange(of: self.editMode) { _, mode in
            if mode == .inactive, self.isSelecting {
                self.selection.removeAll()
                self.isSelecting = false
            }
        }
        #else
        .onChange(of: self.selection) { _, selection in
            let selecting = !selection.isEmpty
            if self.isSelecting != selecting {
                withAnimation {
                    self.isSelecting = selecting
                }
            }
        }
        #endif
        .sheet(item: self.$newPack) { seed in
            if let word = seed.words.first {
                PackEditor(learn: word.sourceLanguage.id, speak: word.targetLanguage.id, seed: seed.words) { _ in
                    self.endSelection()
                }
            }
        }
        .disabled(self.assignment != nil)
        .task(id: self.assignment?.id) {
            guard let assignment else {
                return
            }
            defer { self.assignment = nil }
            do {
                try await self.vocabulary.assign(assignment.words, to: assignment.packID)
                self.endSelection()
                Haptics.selection()
                await self.reminders.reschedule()
            } catch is CancellationError { return }
            catch {
                self.error = error
                Haptics.error()
            }
        }
        .errorAlert(self.$error)
    }

    @ToolbarContentBuilder
    private var selectionToolbar: some ToolbarContent {
        #if os(iOS)
        ToolbarItem(placement: .topBarLeading) {
            Button(self.allSelected ? WordsKitStrings.Words.deselectAll : WordsKitStrings.Words.selectAll) {
                withAnimation {
                    self.selection = self.allSelected ? [] : Set(self.words.map(\.id))
                }
            }
            .disabled(self.words.isEmpty)
        }
        ToolbarItem(placement: .principal) {
            Text(self.selectionTitle)
                .font(.headline)
                .lineLimit(1)
        }
        if !self.usesBottomBar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                self.selectionActionButtons
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(WordsKitStrings.Words.done, systemImage: "checkmark", role: .confirm) {
                self.endSelection()
            }
            .keyboardShortcut(.cancelAction)
        }
        if self.usesBottomBar {
            ToolbarItemGroup(placement: .bottomBar) {
                if !self.archived {
                    self.packMenu(self.selectedWords)
                        .disabled(self.selection.isEmpty)
                }
                self.archiveSelectionButton
            }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                self.deleteSelectionButton
            }
        }
        #else
        ToolbarItem(placement: .status) {
            Text(self.selectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        ToolbarItemGroup(placement: .primaryAction) {
            self.selectionActionButtons
        }
        ToolbarItem(placement: .cancellationAction) {
            Button(WordsKitStrings.Words.done, systemImage: "xmark") {
                self.endSelection()
            }
            .keyboardShortcut(.cancelAction)
        }
        #endif
    }

    @ViewBuilder
    private var selectionActionButtons: some View {
        if !self.archived {
            self.packMenu(self.selectedWords)
                .disabled(self.selection.isEmpty)
        }
        self.archiveSelectionButton
        self.deleteSelectionButton
    }

    private var archiveSelectionButton: some View {
        Button(
            self.archived ? WordsKitStrings.Words.restore : WordsKitStrings.Words.archive,
            systemImage: self.archived ? "arrow.uturn.backward" : "archivebox",
        ) {
            self.archive(self.selectedWords.map(\.id))
        }
        .disabled(self.selection.isEmpty)
    }

    private var deleteSelectionButton: some View {
        Button(WordsKitStrings.Words.delete, systemImage: "trash", role: .destructive) {
            self.confirmingDelete = true
        }
        .disabled(self.selection.isEmpty)
    }

    private func startSelection(with id: Word.ID) {
        withAnimation {
            self.selection = [id]
            #if os(iOS)
            self.editMode = .active
            #endif
            self.isSelecting = true
        }
    }

    private func endSelection() {
        withAnimation {
            self.selection.removeAll()
            #if os(iOS)
            self.editMode = .inactive
            #endif
            self.isSelecting = false
        }
    }

    private func packMenu(_ words: [Word]) -> some View {
        let moving = words.contains { $0.packID != nil }
        return Menu(
            moving ? WordsKitStrings.Words.moveToPack : WordsKitStrings.Words.addToPack,
            systemImage: "folder.badge.plus",
        ) {
            if let first = words.first, words.allSatisfy({ $0.targetLanguage.id == first.targetLanguage.id }) {
                Button(WordsKitStrings.Packs.create, systemImage: "folder.badge.plus") {
                    self.newPack = PackSeed(words: words)
                }
                let matches = self.packs.filter {
                    Locale.Language(identifier: $0.learn).id == first.sourceLanguage.id &&
                        Locale.Language(identifier: $0.speak).id == first.targetLanguage.id
                }
                if !matches.isEmpty {
                    Section(WordsKitStrings.Words.yourPacks) {
                        ForEach(matches) { pack in
                            Button { self.assignment = Assignment(words: words, packID: pack.id) } label: {
                                PackMenuLabel(pack: pack)
                            }.disabled(words.allSatisfy { $0.packID == pack.id })
                        }
                    }
                }
            } else {
                Text(WordsKitStrings.Words.samePair)
            }
            if moving {
                Divider()
                Button(WordsKitStrings.Words.removeFromPack, systemImage: "folder.badge.minus") {
                    self.assignment = Assignment(words: words, packID: nil)
                }
            }
        }
    }

    private func archive(_ ids: [Word.ID]) {
        self.perform { try self.vocabulary.setArchived(!self.archived, ids: ids) }
    }

    private func delete(_ ids: [Word.ID]) {
        self.perform { try self.vocabulary.delete(ids) }
    }

    private func perform(_ change: () throws -> Void) {
        do {
            try change()
            self.endSelection()
        } catch {
            self.error = error
            Haptics.error()
        }
    }
}
