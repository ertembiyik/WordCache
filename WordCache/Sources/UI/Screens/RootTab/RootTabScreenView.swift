import SwiftUI
import SQLiteData
import NavigatorUI
import SwiftUIIntrospect

struct RootTabScreenView: View {

    @State private var viewModel = RootTabScreenViewModel()

    var body: some View {
        TabView(selection: self.$viewModel.selectedTab) {
            Tab(RootTabItem.words.title,
                systemImage: RootTabItem.words.iconSystemName,
                value: RootTabItem.words) {
                WordsListScreenView(selectedLanguage: self.$viewModel.selectedLanguage,
                                    defaultTranslationLanguage: self.$viewModel.defaultTranslationLanguage,
                                    supportedLanguages: self.viewModel.supportedLanguages)
            }

            Tab(RootTabItem.learn.title,
                systemImage: RootTabItem.learn.iconSystemName,
                value: RootTabItem.learn) {
                LearnScreenView(selectedLanguage: self.$viewModel.selectedLanguage,
                                defaultTranslationLanguage: self.$viewModel.defaultTranslationLanguage,
                                supportedLanguages: self.viewModel.supportedLanguages)
            }

            Tab(RootTabItem.new.title,
                systemImage: RootTabItem.new.iconSystemName,
                value: RootTabItem.new, role: .search) {
                Color.clear
            }
        }
        .introspect(.tabView, on: .iOS(.v26)) { tabBarController in
            tabBarController.delegate = self.viewModel.tabBarDelegateProxy
        }
        .task {
            await self.viewModel.appSettingsObserveTask.value
        }
        .task(id: self.viewModel.defaultTranslationLanguage.id) {
            await self.viewModel.reloadAvailableLanguages()
        }
        .navigate(trigger: self.$viewModel.showsAddNewWordSheet,
                  destination: RootTabScreenViewDestinations.new(source: self.viewModel.selectedLanguage,
                                                                 target: self.viewModel.defaultTranslationLanguage,
                                                                 supportedLanguages: self.viewModel.supportedLanguages)
        )
    }
}

#Preview {
    RootTabScreenView()
}
