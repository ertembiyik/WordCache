import ComponentKit
import SwiftUI

/// What Settings shows over itself: the alerts for a failed change, missing mail, tips and feedback, and the tip sheet.
struct SettingsDialogs: ViewModifier {

    @Binding var error: any Error?

    @Binding var isShowingNoMail: Bool

    @Binding var tips: TipChoices?

    @Binding var hasTipped: Bool

    @Binding var isShowingTipsFailure: Bool

    @Binding var isShowingFeedbackFailure: Bool

    func body(content: Content) -> some View {
        content
            .errorAlert(self.$error)
            .alert(SettingsKitStrings.Feedback.NoMail.title, isPresented: self.$isShowingNoMail) {
                Button(SettingsKitStrings.Feedback.NoMail.copy) {
                    Pasteboard.copy(FeedbackMail.address)
                }
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            } message: {
                Text(SettingsKitStrings.Feedback.NoMail.message(FeedbackMail.address))
            }
            .sheet(item: self.$tips) { choices in
                SupportSheet(tips: choices.tips) {
                    withAnimation {
                        self.hasTipped = true
                    }
                }
            }
            .alert(SettingsKitStrings.Support.LoadFailed.title, isPresented: self.$isShowingTipsFailure) {
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            } message: {
                Text(SettingsKitStrings.Support.LoadFailed.message)
            }
            .alert(SettingsKitStrings.Feedback.failed, isPresented: self.$isShowingFeedbackFailure) {
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            }
    }

}
