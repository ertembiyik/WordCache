import UIKit

final class TabBarDelegateProxy: NSObject, UITabBarControllerDelegate, ObservableObject {

    var shouldSelectIndex: ((Int) -> Bool)?

    func tabBarController(_ tabBarController: UITabBarController,
                          shouldSelect viewController: UIViewController) -> Bool {
        guard let vcs = tabBarController.viewControllers,
              let idx = vcs.firstIndex(of: viewController) else {
            return true
        }

        return self.shouldSelectIndex?(idx) ?? true
    }

}
