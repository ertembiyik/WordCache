#if os(iOS)
import SwiftUI
import UIKit

struct PackTabBar: UIViewControllerRepresentable {
    let hidden: Bool

    func makeUIViewController(context _: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context _: Context) {
        controller.hidden = self.hidden
        controller.apply()
    }

    final class Controller: UIViewController {
        var hidden = false

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            self.apply()
        }

        func apply() {
            guard let tabs = self.tabBarController, tabs.isTabBarHidden != self.hidden else {
                return
            }
            tabs.setTabBarHidden(self.hidden, animated: !UIAccessibility.isReduceMotionEnabled)
        }
    }
}
#endif
