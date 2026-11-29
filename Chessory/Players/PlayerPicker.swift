import SwiftUI

struct PlayerPicker: View {
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: Player?
    let excluded: Player?
    @State private var friends: [Player] = []
    @State private var state = LoadState.loading

    private var choices: [Player] {
        friends.filter { $0.id != excluded?.id }
    }

    private var isLoading: Bool {
        if sharing.status == .signingIn { return true }
        if case .loading = state { return true }
        return false
    }

    private var footer: String? {
        guard choices.isEmpty, !isLoading else { return nil }
        switch (sharing.status, state) {
        case (.signedOut, _): return "Sign in to Game Center in Settings to play against friends."
        case (_, .accessDenied): return "Allow Chessory to see your Game Center friends in Settings."
        case (_, .failed(let message)): return message
        default: return "No Game Center friends found."
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row(nil)
                    if let me = sharing.me, me.id != excluded?.id {
                        row(me)
                    }
                }
                Section {
                    ForEach(choices) { friend in
                        row(friend)
                    }
                    if choices.isEmpty, isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    }
                } footer: {
                    if let footer {
                        Text(footer)
                    }
                }
            }
            .navigationTitle("Choose player")
            .navigationBarTitleDisplayMode(.inline)
        }
        .frame(minWidth: 320, minHeight: 360)
        .presentationDetents([.medium, .large])
        .task(id: sharing.status) {
            await load()
        }
    }

    private func row(_ player: Player?) -> some View {
        Button {
            selection = player
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Group {
                    if let player {
                        PlayerAvatar(player: player, size: 36)
                    } else {
                        Image(systemName: "person.crop.circle.badge.xmark")
                            .font(.system(size: 30))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 36, height: 36)
                Text(player?.name ?? "None")
                    .foregroundStyle(Color.primary)
                Spacer()
                if selection?.id == player?.id {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                }
            }
            .contentShape(.rect)
        }
    }

    private func load() async {
        do {
            friends = try await sharing.friends()
            state = .loaded
        } catch FriendSharing.FriendsError.accessDenied {
            state = .accessDenied
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
