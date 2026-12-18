public import SwiftUI
#if os(iOS)
import UIKit
#endif

extension View {

    /// Hides the enclosing tab bar with a Reduce Motion-aware transition on iOS; a no-op on macOS.
    public func tabBarHidden(_ hidden: Bool) -> some View {
        #if os(iOS)
        self.background {
            TabBarVisibility(hidden: hidden)
        }
        #else
        self
        #endif
    }

}

#if os(iOS)
private struct TabBarVisibility: UIViewControllerRepresentable {

    let hidden: Bool

    func makeUIViewController(context _: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context _: Context) {
        controller.hidden = self.hidden
        controller.applyIfVisible()
    }

    final class Controller: UIViewController {
        var hidden = false

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            self.apply()
        }

        func applyIfVisible() {
            guard self.isViewLoaded, self.view.window != nil else {
                return
            }
            self.apply()
        }

        private func apply() {
            guard let tabs = self.tabBarController, tabs.isTabBarHidden != self.hidden else {
                return
            }
            tabs.setTabBarHidden(self.hidden, animated: !UIAccessibility.isReduceMotionEnabled)
        }
    }

}
#endif
