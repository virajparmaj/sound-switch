import SoundSwitchCore
import SwiftUI

struct ProfilesView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Profiles")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(NeonPalette.foreground)
                    .textCase(.uppercase)

                Spacer()

                Text("\(viewModel.profiles.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(NeonPalette.muted)
            }

            NeonCard(accent: NeonPalette.orange) {
                VStack(alignment: .leading, spacing: 9) {
                    TextField("Profile name", text: $viewModel.profileDraftName)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(NeonPalette.foreground)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(NeonPalette.background.opacity(0.72), in: RoundedRectangle(cornerRadius: 7))

                    TextField("Notes", text: $viewModel.profileDraftNotes)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(NeonPalette.foreground)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(NeonPalette.background.opacity(0.72), in: RoundedRectangle(cornerRadius: 7))

                    Picker("Fallback", selection: $viewModel.selectedFallbackOutputID) {
                        Text("No fallback").tag(Optional<String>.none)
                        ForEach(viewModel.outputDevices.filter(\.isAvailable)) { device in
                            Text(device.name).tag(Optional(device.id))
                        }
                    }
                    .font(.system(size: 12, weight: .medium))
                    .pickerStyle(.menu)

                    NeonButton(
                        title: "Save Current",
                        systemImage: "plus.circle.fill",
                        accent: NeonPalette.orange,
                        isProminent: true
                    ) {
                        viewModel.saveCurrentProfile()
                    }
                }
            }

            if viewModel.profiles.isEmpty {
                Text("Profiles appear after saving the current route.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 7) {
                    ForEach(viewModel.profiles) { profile in
                        profileRow(profile)
                    }
                }
            }
        }
        .confirmationDialog(
            "Delete profile?",
            isPresented: Binding(
                get: { viewModel.pendingProfileDeletion != nil },
                set: { presented in
                    if !presented {
                        viewModel.pendingProfileDeletion = nil
                    }
                }
            ),
            presenting: viewModel.pendingProfileDeletion
        ) { profile in
            Button("Delete \(profile.name)", role: .destructive) {
                viewModel.deleteProfile(profile)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func profileRow(_ profile: AudioProfile) -> some View {
        HStack(spacing: 8) {
            if viewModel.editingProfileID == profile.id {
                TextField("Profile name", text: $viewModel.editingProfileName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(NeonPalette.foreground)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background(NeonPalette.cardRaised, in: RoundedRectangle(cornerRadius: 7))

                Button {
                    viewModel.commitRename(profile)
                } label: {
                    Image(systemName: "checkmark")
                        .foregroundStyle(NeonPalette.green)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Save name")
            } else {
                Button {
                    viewModel.applyProfile(profile)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile.name)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(NeonPalette.foreground)
                            .lineLimit(1)

                        Text(profile.outputDeviceName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(NeonPalette.muted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.beginRename(profile)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(NeonPalette.cyan)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Rename profile")

                Button {
                    viewModel.pendingProfileDeletion = profile
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(NeonPalette.pink)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete profile")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(NeonPalette.purple.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(NeonPalette.purple.opacity(0.32), lineWidth: 0.7)
        )
    }
}
