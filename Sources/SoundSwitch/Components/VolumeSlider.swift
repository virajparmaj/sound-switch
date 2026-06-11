import SwiftUI

/// Compact output-volume slider with a local drag value that commits on release.
struct VolumeSlider: View {
    let value: Float
    let onCommit: (Float) -> Void

    @State private var localValue: Float

    init(value: Float, onCommit: @escaping (Float) -> Void) {
        self.value = value
        self.onCommit = onCommit
        _localValue = State(initialValue: value)
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(NeonPalette.muted)

            Slider(value: $localValue, in: 0...1) { editing in
                if !editing {
                    onCommit(localValue)
                }
            }
            .controlSize(.small)
            .tint(NeonPalette.green)

            Text("\(Int((localValue * 100).rounded()))%")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(NeonPalette.green)
                .frame(width: 34, alignment: .trailing)
                .monospacedDigit()
        }
        .onChange(of: value) { _, newValue in
            localValue = newValue
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Output volume")
        .accessibilityValue("\(Int((localValue * 100).rounded())) percent")
    }
}
