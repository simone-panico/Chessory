import SwiftUI

struct PlayersCard: View {
    private enum Seat: Identifiable {
        case top, bottom

        var id: Self { self }

        var other: Seat {
            self == .top ? .bottom : .top
        }

        var player: ReferenceWritableKeyPath<GameRecorder, Player?> {
            self == .top ? \.topPlayer : \.bottomPlayer
        }
    }

    @Environment(GameRecorder.self) private var recorder
    @Environment(FriendSharing.self) private var sharing
    @State private var editing: Seat?

    var body: some View {
        HStack(alignment: .top) {
            slot(.bottom)
            Text("vs")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.tertiary)
                .frame(height: 56)
            slot(.top)
        }
        .padding()
        .animation(.snappy, value: recorder.topPlayer)
        .animation(.snappy, value: recorder.bottomPlayer)
        .frame(maxWidth: .infinity)
        .background(.background.secondary, in: .rect(cornerRadius: 24))
        .sheet(item: $editing) { seat in
            PlayerPicker(selection: binding(seat), excluded: recorder[keyPath: seat.other.player])
        }
    }

    private func slot(_ seat: Seat) -> some View {
        let player = recorder[keyPath: seat.player]
        return Button {
            editing = seat
        } label: {
            VStack(spacing: 6) {
                if let player {
                    PlayerAvatar(player: player, size: 56)
                } else {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 48))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .frame(width: 56, height: 56)
                }
                if let player {
                    Text(player.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func binding(_ seat: Seat) -> Binding<Player?> {
        Binding {
            recorder[keyPath: seat.player]
        } set: { player in
            recorder[keyPath: seat.player] = player
            if let player, let me = sharing.me, player.id != me.id, recorder[keyPath: seat.other.player] == nil {
                recorder[keyPath: seat.other.player] = me
            }
        }
    }
}
