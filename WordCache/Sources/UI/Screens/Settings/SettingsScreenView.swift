import SwiftUI
import NavigatorUI

struct SettingsScreenView: View {

    @State private var viewModel = SettingsScreenViewModel()

    var body: some View {
        ManagedNavigationStack {
            List {
                Section {
                    SettingCellView(
                        title: "Default translation language"
                    ) {
                        Menu {
                            ForEach(self.viewModel.supportedLanguages) { language in
                                Button {
                                    Task {
                                        await self.viewModel.updateDefaultTranslationLanguage(language)
                                    }
                                } label: {
                                    HStack {
                                        Text(
                                            "\(language.fullDisplayName) \(LanguageFlags.all[language.id] ?? "🏳️")"
                                        )

                                        Spacer()

                                        if self.viewModel.defaultTranslationLanguage.id == language.id {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text(
                                    "\(self.viewModel.defaultTranslationLanguage.displayName) \(LanguageFlags.all[self.viewModel.defaultTranslationLanguage.id] ?? "🏳️")"
                                )

                                Image(systemName: "chevron.up.chevron.down")
                            }
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.primary)
                        }
                    }

                    SettingCellView(
                        title: "Max session cards",
                    ) {
                        Stepper(
                            value: Binding(
                                get: { self.viewModel.maxSwipeSessionCards },
                                set: { newValue in
                                    self.viewModel.updateMaxSwipeSessionCards(newValue)
                                }
                            ),
                            in: 1...50
                        ) {
                            HStack(spacing: 0) {
                                Spacer()
                                
                                Text("\(self.viewModel.maxSwipeSessionCards)")
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.primary)
                                    .fixedSize()
                            }
                        }
                    }

                    SettingCellView(
                        title: "Swipes to learn"
                    ) {
                        Stepper(
                            value: Binding(
                                get: { self.viewModel.swipesToLearn },
                                set: { newValue in
                                    self.viewModel.updateSwipesToLearn(newValue)
                                }
                            ),
                            in: 1...10
                        ) {
                            HStack(spacing: 0) {
                                Spacer()

                                Text("\(self.viewModel.swipesToLearn)")
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.primary)
                                    .fixedSize()
                            }

                        }
                    }
                } header: {
                    Text("Learning")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await self.viewModel.load()
            }
            .task {
                await self.viewModel.appSettingsObserveTask.value
            }
            .errorAlert(error: self.$viewModel.error)
        }
    }

}
