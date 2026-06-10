import SoundSwitchCore
import SwiftUI

struct DeviceListView: View {
    let title: String
    let devices: [AudioDevice]
    let emptyMessage: String
    let action: (AudioDevice) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader

            if devices.isEmpty {
                Text(emptyMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 7) {
                    ForEach(devices) { device in
                        DeviceRow(device: device) {
                            action(device)
                        }
                    }
                }
            }
        }
    }

    private var sectionHeader: some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(NeonPalette.foreground)
                .textCase(.uppercase)

            Spacer()

            Text("\(devices.filter(\.isAvailable).count)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(NeonPalette.muted)
        }
    }
}
