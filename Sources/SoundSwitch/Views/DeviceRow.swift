import SoundSwitchCore
import SwiftUI

struct DeviceRow: View {
    let device: AudioDevice
    let action: () -> Void

    private var isSelected: Bool {
        device.isDefaultInput || device.isDefaultOutput
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : iconName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(device.isAvailable ? accentColor : NeonPalette.muted)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 3) {
                    Text(device.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(device.isAvailable ? NeonPalette.foreground : NeonPalette.muted)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    HStack(spacing: 5) {
                        if device.isInput {
                            Text("IN")
                        }
                        if device.isInput && device.isOutput {
                            Text("·")
                        }
                        if device.isOutput {
                            Text("OUT")
                        }
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                }

                Spacer(minLength: 6)

                tags
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(rowBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(
                        isSelected
                            ? NeonPalette.green.opacity(0.75) : accentColor.opacity(device.isAvailable ? 0.18 : 0.08),
                        lineWidth: isSelected ? 1.1 : 0.7)
            )
            .shadow(color: isSelected ? NeonPalette.green.opacity(0.18) : .clear, radius: 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!device.isAvailable)
        .opacity(device.isAvailable ? 1 : 0.55)
    }

    private var tags: some View {
        HStack(spacing: 5) {
            if !device.isAvailable {
                NeonTag(text: "Missing", color: NeonPalette.yellow)
            }

            if device.deviceType != .unknown {
                NeonTag(text: device.deviceType.displayName, color: accentColor)
            }
        }
    }

    private var rowBackground: Color {
        if isSelected {
            return NeonPalette.green.opacity(0.08)
        }
        return NeonPalette.cardRaised.opacity(device.isAvailable ? 1 : 0.55)
    }

    private var accentColor: Color {
        switch device.deviceType {
        case .builtIn:
            NeonPalette.green
        case .headphones:
            NeonPalette.orange
        case .bluetooth:
            NeonPalette.cyan
        case .airplay:
            NeonPalette.pink
        case .virtual:
            NeonPalette.purple
        case .aggregate:
            NeonPalette.yellow
        case .unknown:
            NeonPalette.cyan
        }
    }

    private var iconName: String {
        switch device.deviceType {
        case .builtIn:
            "laptopcomputer"
        case .headphones:
            "headphones"
        case .bluetooth:
            "dot.radiowaves.left.and.right"
        case .airplay:
            "airplayaudio"
        case .virtual:
            "waveform.path.badge.plus"
        case .aggregate:
            "square.stack.3d.up"
        case .unknown:
            "speaker.wave.2"
        }
    }
}
