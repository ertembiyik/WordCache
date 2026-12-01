import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Today's practice for the selected language: due words, then new ones, one swipe each.
public struct LearnView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = LearnModel()

    @State private var languages = [Locale.Language]()

    @Injected(\Container.vocabulary) private var vocabulary

    private let onAddWord: () -> Void

    private let onOpenSettings: () -> Void

    public init(onAddWord: @escaping () -> Void, onOpenSettings: @escaping () -> Void) {
        self.onAddWord = onAddWord
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        NavigationStack {
            self.content
                .navigationTitle(self.settings?.selectedLanguage.titleWithFlag ?? "")
                .toolbarTitleDisplayMode(.inlineLarge)
                .toolbar {
                    ToolbarItem {
                        LanguageMenu(languages: self.languages, selection: self.languageBinding)
                    }
                    ToolbarSpacer(.fixed)
                    ToolbarItem {
                        Button(LearnKitStrings.Learn.settings, systemImage: "gear", action: self.onOpenSettings)
                    }
                }
                .task(id: self.settings?.selectedLanguage) {
                    await self.model.load()
                }
                .task {
                    self.languages = await SupportedLanguages.load()
                }
                .errorAlert(self.$model.error)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()

        case .caughtUp(let stats):
            CaughtUpView(stats: stats, onAddWord: self.onAddWord)
                .transition(.blurReplace)

        case .session(let session):
            SessionView(session: session, speaksAutomatically: self.settings?.speaksAutomatically ?? false, model: self.model)
                .id(session.id)
                .transition(.blurReplace)

        case .summary(let summary):
            SummaryView(summary: summary, model: self.model)
                .transition(.blurReplace)
        }
    }

    private var languageBinding: Binding<Locale.Language> {
        Binding {
            self.settings?.selectedLanguage ?? Locale.Language(identifier: "en")
        } set: { language in
            do {
                try self.vocabulary.updateSettings { $0.selectedLanguage = language }
            } catch {
                self.model.error = error
            }
        }
    }

}
