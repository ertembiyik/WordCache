import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import SwiftUI
import WordModelKit

struct PackEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders
    @FetchAll private var available: [Word]
    @State private var selected: Set<UUID>
    @State private var title: String
    @State private var color: WordPack.Tint
    @State private var icon: WordPack.Icon
    @State private var author: String
    @State private var times: [Date]
    @State private var typed = [WordPackDocument.Card]()
    @State private var term = ""
    @State private var translation = ""
    @State private var saving = false
    @State private var error: any Error?

    let learn: String
    let speak: String
    let original: PackSnapshot?
    let saved: (UUID) -> Void

    init(learn: String, speak: String, original: PackSnapshot? = nil, saved: @escaping (UUID) -> Void) {
        self.learn = learn
        self.speak = speak
        self.original = original
        self.saved = saved
        let pack = original?.pack
        self._color = State(initialValue: pack?.color ?? PackCover(starterKey: nil, title: pack?.title ?? "").tint)
        self._icon = State(initialValue: pack?.icon ?? .stack)
        self._title = State(initialValue: original?.pack.title ?? "")
        self._author = State(initialValue: original?.pack.author ?? "")
        self._times = State(initialValue: original?.pack.minutes.map { ReminderTime.date(minute: $0) } ?? [])
        self._selected = State(initialValue: Set(original?.words.map(\.id) ?? []))
        self._available = FetchAll(Word.where {
            $0.sourceLanguage.eq(Locale.Language(identifier: learn)) && $0.targetLanguage.eq(Locale.Language(identifier: speak))
                && !$0.isArchived && $0.packID.is(nil)
        }.order { $0.createdAt.desc() })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(WordsKitStrings.Packs.title, text: self.$title)
                    TextField(WordsKitStrings.Packs.author, text: self.$author)
                } header: {
                    PackByline(author: nil, learn: self.learn, speak: self.speak).textCase(nil)
                }
                Section { PackCoverPicker(color: self.$color, icon: self.$icon) }
                Section { self.suggestions }
                Section(ComponentKitStrings.Pack.words(self.selected.count + self.typed.count)) {
                    self.words
                }
            }
            .formStyle(.grouped)
            .scrollDismissesKeyboard(.interactively)
            .softEdges()
            .navigationTitle(self.original == nil ? WordsKitStrings.Packs.create : WordsKitStrings.Packs.edit)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(WordsKitStrings.Packs.cancel) { self.dismiss() } }
            }
            .safeAreaBar(edge: .bottom) {
                Button(WordsKitStrings.Packs.save) { self.saving = true }
                    .buttonStyle(.primary).padding().readableWidth()
                    .disabled(self.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        (self.selected.isEmpty && self.typed.isEmpty) || !self.term.isEmpty || !self.translation.isEmpty)
            }
            .disabled(self.saving)
            .task(id: self.saving) {
                if self.saving {
                    await self.save()
                }
            }
            .errorAlert(self.$error)
        }.packSheet()
    }

    private var suggestions: some View {
        Group {
            Toggle(WordsKitStrings.Packs.suggest, isOn: Binding(get: { !self.times.isEmpty }, set: { on in
                self.times = on ? [ReminderTime.date(minute: ReminderTime.morning)] : []
            }))
            if !self.times.isEmpty {
                HStack {
                    ForEach(self.times.indices, id: \.self) { index in
                        DatePicker(
                            WordsKitStrings.Packs.reminders,
                            selection: self.$times[index],
                            displayedComponents: .hourAndMinute,
                        )
                        .labelsHidden()
                    }
                    Button(WordsKitStrings.Packs.second, systemImage: self.times.count == 1 ? "plus.circle" : "minus.circle") {
                        if self.times.count == 1 {
                            self.times.append(ReminderTime.date(minute: ReminderTime.evening))
                        } else {
                            self.times.removeLast()
                        }
                    }.labelStyle(.iconOnly).buttonStyle(.borderless)
                }
            }
        }.toggleStyle(.switch)
    }

    private var words: some View {
        Group {
            HStack {
                TextField(WordsKitStrings.Packs.word, text: self.$term)
                Divider()
                TextField(WordsKitStrings.Packs.translation, text: self.$translation)
                Button(WordsKitStrings.Packs.addWord, systemImage: "plus.circle.fill") {
                    self.typed.append(.init(
                        word: self.term.trimmingCharacters(in: .whitespacesAndNewlines),
                        translation: self.translation.trimmingCharacters(in: .whitespacesAndNewlines),
                    ))
                    self.term = ""
                    self.translation = ""
                }.buttonStyle(.borderless).labelStyle(.iconOnly)
                    .disabled(self.term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || self.translation
                        .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            ForEach(Array(self.typed.enumerated()), id: \.offset) { index, card in
                HStack {
                    LabeledContent(card.word, value: card.translation)
                    Button(WordsKitStrings.Words.delete, systemImage: "minus.circle") { self.typed.remove(at: index) }
                        .labelStyle(.iconOnly).buttonStyle(.borderless)
                }
            }
            ForEach((self.original?.words ?? []) + self.available) { word in
                Button {
                    if self.selected.remove(word.id) == nil {
                        self.selected.insert(word.id)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: self.selected.contains(word.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(self.selected.contains(word.id) ? Color.accentColor : Color.secondary)
                        LabeledContent(word.term, value: word.translation)
                    }.contentShape(.rect)
                }.buttonStyle(.plain).accessibilityAddTraits(self.selected.contains(word.id) ? .isSelected : [])
            }
        }
    }

    private func save() async {
        let times = self.times.map { date in
            let minute = ReminderTime.minute(of: date)
            return String(format: "%02d:%02d", minute / 60, minute % 60)
        }
        let author = self.author.isEmpty ? nil : self.author
        do {
            let result: PackSnapshot
            if let original {
                let ids = Set(original.words.map(\.id))
                result = try await self.vocabulary.updatePack(
                    original,
                    title: self.title,
                    author: author,
                    times: times,
                    color: self.color,
                    icon: self.icon,
                    attach: self.selected.subtracting(ids),
                    remove: ids.subtracting(self.selected),
                    add: self.typed,
                )
                await self.reminders.reschedule()
            } else {
                let existing = self.available.filter { self.selected.contains($0.id) }
                let cards = existing.map { WordPackDocument.Card(word: $0.term, translation: $0.translation) } + self.typed
                let document = try WordPackDocument(
                    title: self.title,
                    color: self.color,
                    icon: self.icon,
                    author: author,
                    learn: self.learn,
                    speak: self.speak,
                    reminders: times,
                    cards: cards,
                )
                result = try await self.vocabulary.importPack(document, existing: self.selected)
            }
            self.dismiss()
            self.saved(result.pack.id)
        } catch {
            self.saving = false
            self.error = error
        }
    }
}
