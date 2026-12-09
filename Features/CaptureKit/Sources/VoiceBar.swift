import SwiftUI

/// While listening: bars that march left the whole time, so it's clear voice mode is on, and rise with the voice.
struct VoiceBar: View {

    /// Oldest first; a new bar joins on the right every `CaptureModel.levelInterval`.
    let levels: [VoiceLevel]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(self.levels) { level in
                Capsule()
                    .fill(Color.red)
                    .frame(width: 4, height: 4 + CGFloat(level.value) * 28)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .clipShape(.capsule)
        .glassEffect(.regular, in: .capsule)
        // Linear over exactly one interval: each step picks up where the last ended, so the march never pauses.
        .animation(self.reduceMotion ? nil : .linear(duration: 0.08), value: self.levels.last?.id)
        .accessibilityElement()
        .accessibilityLabel(CaptureKitStrings.Capture.listening)
    }

}
