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
    @ViewBuilder let header: () -> Header

    @State private var revealedIDs = Set<Word.ID>()
    @State private var selection: Set<Word.ID>?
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

    var body: some View {
        List(selection: Binding(self.$selection)) {
            self.header()
                .selectionDisabled()
                .disabled(self.selection != nil)
            ForEach(self.words) { word in
                WordListRow(
                    word: word,
                    selecting: self.selection != nil,
                    isTranslationHidden: self.isTranslationHidden && !self.revealedIDs.contains(word.id),
                    onToggleReveal: {
                        if self.revealedIDs.remove(word.id) == nil {
                            self.revealedIDs.insert(word.id)
                        }
                    },
                    onSelect: { withAnimation { self.selection = [word.id] } },
                    onArchive: { self.archive([word.id]) },
                    onDelete: { self.delete([word.id]) },
                    packMenu: { self.packMenu([word]) },
                )
                .tag(word.id)
            }
        }
        #if os(iOS)
        .environment(\.editMode, .constant(self.selection == nil ? .inactive : .active))
        #endif
        .safeAreaBar(edge: .bottom) {
            if let selection {
                self.actions(self.words.filter { selection.contains($0.id) })
            }
        }
        .onChange(of: self.isTranslationHidden) { self.revealedIDs.removeAll() }
        .onChange(of: self.words.map(\.id)) { _, ids in
            guard let selection else {
                return
            }
            let remaining = selection.intersection(ids)
            self.selection = remaining.isEmpty ? nil : remaining
        }
        .sheet(item: self.$newPack) { seed in
            if let word = seed.words.first {
                PackEditor(learn: word.sourceLanguage.id, speak: word.targetLanguage.id, seed: seed.words) { _ in
                    self.selection = nil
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
                self.selection = nil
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

    private func actions(_ selected: [Word]) -> some View {
        let ids = selected.map(\.id)
        let count = ComponentKitStrings.Pack.words(selected.count)
        return HStack(spacing: 8) {
            Button(WordsKitStrings.Packs.cancel, systemImage: "xmark") {
                withAnimation { self.selection = nil }
            }
            .keyboardShortcut(.cancelAction)
            Text(count).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Group {
                if !self.archived {
                    self.packMenu(selected)
                }
                Button(
                    self.archived ? WordsKitStrings.Words.restore : WordsKitStrings.Words.archive,
                    systemImage: self.archived ? "arrow.uturn.backward" : "archivebox",
                ) { self.archive(ids) }
                Button(WordsKitStrings.Words.delete, systemImage: "trash", role: .destructive) {
                    self.confirmingDelete = true
                }
                .confirmationDialog(
                    WordsKitStrings.Words.deleteSelection,
                    isPresented: self.$confirmingDelete,
                    titleVisibility: .visible,
                ) {
                    Button(WordsKitStrings.Words.delete, role: .destructive) { self.delete(ids) }
                    Button(WordsKitStrings.Packs.cancel, role: .cancel) { }
                } message: { Text(count) }
            }
            .disabled(selected.isEmpty)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .readableWidth()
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
            self.selection = nil
        } catch {
            self.error = error
            Haptics.error()
        }
    }
}
