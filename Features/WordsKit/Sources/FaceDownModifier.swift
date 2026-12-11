#if os(iOS)
import CoreMotion
import SwiftUI

extension View {

    /// Calls `action` when the phone is turned face down and back up while this view is on screen.
    func onFaceDownAndUp(_ action: @escaping () -> Void) -> some View {
        self.modifier(FaceDownModifier(action: action))
    }

}

private struct FaceDownModifier: ViewModifier {

    let action: () -> Void

    @State private var motionManager = CMMotionManager()

    @State private var wasFaceDown = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                self.start()
            }
            .onDisappear {
                self.motionManager.stopDeviceMotionUpdates()
            }
    }

    private func start() {
        guard self.motionManager.isDeviceMotionAvailable, !self.motionManager.isDeviceMotionActive else {
            return
        }

        self.motionManager.deviceMotionUpdateInterval = 0.2
        self.motionManager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let gravity = motion?.gravity.z else {
                return
            }

            if gravity > 0.8 {
                self.wasFaceDown = true
            } else if gravity < -0.3, self.wasFaceDown {
                self.wasFaceDown = false
                self.action()
            }
        }
    }

}
#endif
