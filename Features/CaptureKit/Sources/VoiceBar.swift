import SwiftUI

/// While listening: bars that rise with the voice and scroll left, so it's clear the microphone hears you.
struct VoiceBar: View {

    let levels: [Float]

    /// The speech model is still downloading: the bars breathe instead of following the microphone.
    let isPreparing: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(self.levels.indices, id: \.self) { index in
                Capsule()
                    .fill(Color.red)
                    .frame(width: 4, height: self.height(of: index))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .glassEffect(.regular, in: .capsule)
        .phaseAnimator([false, true]) { content, phase in
            content.opacity(self.isPreparing && phase ? 0.5 : 1)
        }
        .animation(self.reduceMotion ? nil : .spring(duration: 0.12, bounce: 0), value: self.levels)
        .accessibilityElement()
        .accessibilityLabel(CaptureKitStrings.Capture.listening)
    }

    /// 4 pt at silence, up to 32 pt; the newest samples are on the right.
    private func height(of index: Int) -> CGFloat {
        guard !self.isPreparing else {
            return 4
        }

        return 4 + CGFloat(self.levels[index]) * 28
    }

}
