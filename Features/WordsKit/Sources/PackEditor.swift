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
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    PackByline(author: nil, learn: self.learn, speak: self.speak)
                    TextField(WordsKitStrings.Packs.title, text: self.$title).font(.title3.bold()).padding(.vertical, 12)
                    TextField(WordsKitStrings.Packs.author, text: self.$author)
                    self.suggestions
                    self.words
                }.padding(20).readableWidth()
            }
            .textFieldStyle(.roundedBorder)
            .navigationTitle(self.original == nil ? WordsKitStrings.Packs.create : WordsKitStrings.Packs.edit)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(WordsKitStrings.Packs.cancel) { self.dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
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
        VStack(alignment: .leading) {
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
        }.toggleStyle(.switch).padding(.vertical, 20)
    }

    private var words: some View {
        Group {
            Text(ComponentKitStrings.Pack.words(self.selected.count + self.typed.count)).font(.headline).padding(.bottom, 10)
            HStack {
                TextField(WordsKitStrings.Packs.word, text: self.$term)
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
            }.padding(.bottom, 10)
            ForEach(Array(self.typed.enumerated()), id: \.offset) { index, card in
                HStack {
                    LabeledContent(card.word, value: card.translation)
                    Button(WordsKitStrings.Words.delete, systemImage: "minus.circle") { self.typed.remove(at: index) }
                        .labelStyle(.iconOnly)
                }.padding(.vertical, 10)
                DashedDivider()
            }
            ForEach((self.original?.words ?? []) + self.available) { word in
                Button {
                    if self.selected.remove(word.id) == nil {
                        self.selected.insert(word.id)
                    }
                } label: {
                    HStack {
                        LabeledContent(word.term, value: word.translation)
                        Image(systemName: self.selected.contains(word.id) ? "checkmark.circle.fill" : "circle")
                    }.padding(.vertical, 14).contentShape(.rect)
                }.buttonStyle(.plain).accessibilityAddTraits(self.selected.contains(word.id) ? .isSelected : [])
                DashedDivider()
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
