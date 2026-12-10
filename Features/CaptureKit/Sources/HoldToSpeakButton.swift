import ComponentKit
import SwiftUI

/// Hold to talk and let go to translate; slide away to cancel. A quick tap keeps listening until the next tap.
struct HoldToSpeakButton: View {

    /// A press shorter than this is a tap, which switches to tap-to-stop listening.
    private static let tapDuration = Duration.milliseconds(350)

    private static let cancelDistance: CGFloat = 80

    let listening: CaptureModel.Listening

    let onStart: () -> Void

    let onFinish: () -> Void

    let onCancel: () -> Void

    @State private var pressStart: ContinuousClock.Instant?

    @State private var isCancelling = false

    @State private var startedThisPress = false

    var body: some View {
        let isActive = self.listening != .idle
        Image(systemName: self.isCancelling ? "xmark" : "mic.fill")
            .font(.title3.weight(.semibold))
            .foregroundStyle(isActive ? Color.white : .primary)
            .frame(width: 52, height: 52)
            .glassEffect(isActive ? .regular.tint(.red).interactive() : .regular.interactive(), in: .circle)
            .scaleEffect(isActive ? 1.15 : 1)
            .animation(.spring(duration: 0.25), value: isActive)
            .contentShape(.circle)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        self.handleChange(value)
                    }
                    .onEnded { _ in
                        self.handleEnd()
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(isActive ? CaptureKitStrings.Capture.stopListening : CaptureKitStrings.Capture.startListening)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                isActive ? self.onFinish() : self.onStart()
            }
    }

    private func handleChange(_ value: DragGesture.Value) {
        if self.pressStart == nil {
            self.pressStart = .now
            self.startedThisPress = self.listening == .idle
            if self.startedThisPress {
                self.onStart()
            }
        }

        let isCancelling = hypot(value.translation.width, value.translation.height) > Self.cancelDistance
        if isCancelling != self.isCancelling {
            self.isCancelling = isCancelling
            Haptics.selection()
        }
    }

    private func handleEnd() {
        defer {
            self.pressStart = nil
            self.isCancelling = false
        }

        guard let pressStart = self.pressStart else {
            return
        }

        if self.isCancelling {
            self.onCancel()
        } else if !self.startedThisPress || pressStart.duration(to: .now) >= Self.tapDuration {
            self.onFinish()
        }
    }

}
