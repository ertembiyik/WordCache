import ComponentKit
import FactoryKit
import RemindersKit
import SwiftUI
import WordModelKit

struct PackReminderRow: View {
    let minutes: [Int]
    let enabled: Bool
    let change: (Bool) async throws -> Void

    @Injected(\Container.reminders) private var reminders
    @State private var denied = false
    @State private var pending: Bool?
    @State private var error: any Error?

    var body: some View {
        Toggle(isOn: Binding(get: { self.pending ?? self.enabled }, set: { self.pending = $0 })) {
            VStack(alignment: .leading) {
                Text(WordsKitStrings.Packs.reminders)
                Text(self.minutes.map { ReminderTime.formatted(minute: $0) }.formatted(.list(type: .and)))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }.toggleStyle(.switch).padding(.vertical, 12)
            .disabled(self.pending != nil)
            .task(id: self.pending) {
                guard let requested = self.pending else {
                    return
                }
                defer { self.pending = nil }
                if requested, await self.reminders.requestPermission() != .allowed {
                    self.denied = true
                    return
                }
                do {
                    try Task.checkCancellation()
                    try await self.change(requested)
                } catch { self.error = error }
            }
            .alert(WordsKitStrings.Packs.denied, isPresented: self.$denied) { }
            .errorAlert(self.$error)
    }
}

struct PackByline: View {
    let author: String?
    let learn: String
    let speak: String

    var body: some View {
        HStack {
            if let author {
                Text(WordsKitStrings.Packs.from(author))
            }
            Text(WordsKitStrings.Packs.pair(
                Locale.Language(identifier: self.learn).displayName,
                Locale.Language(identifier: self.speak).displayName,
            ))
        }.font(.subheadline).foregroundStyle(.secondary)
    }
}
