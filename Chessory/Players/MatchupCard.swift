import ChessnutProtocol
import ChessRules
import SwiftUI

struct MatchupCard: View {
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

    private let avatarSize: CGFloat = 72

    var body: some View {
        let timeControl = recorder.clock.timeControl
        HStack(alignment: .top) {
            slot(.bottom)
            VStack(spacing: 8) {
                VStack(spacing: 2) {
                    Text(timeControl.label)
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(timeControl.category)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .fixedSize()
                .frame(height: avatarSize)
                if recorder.clockSettings.isAutomatic {
                    Button("Swap colors", systemImage: "arrow.left.arrow.right", action: recorder.swapPlayers)
                        .labelStyle(.iconOnly)
                        .fontWeight(.semibold)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .disabled(recorder.topPlayer == nil && recorder.bottomPlayer == nil)
                }
            }
            slot(.top)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(Color.accentColor.opacity(0.08), in: .rect(cornerRadius: 28))
        .animation(.snappy, value: recorder.topPlayer)
        .animation(.snappy, value: recorder.bottomPlayer)
        .animation(.snappy, value: timeControl)
        .sheet(item: $editing) { seat in
            PlayerPicker(selection: binding(seat), excluded: recorder[keyPath: seat.other.player])
        }
    }

    private func slot(_ seat: Seat) -> some View {
        let player = recorder[keyPath: seat.player]
        let side = seat == .top ? recorder.clock.topSide : recorder.clock.topSide.opponent
        let isAutomatic = recorder.clockSettings.isAutomatic
        return PlayerSlot(player: player, size: avatarSize, side: isAutomatic && player != nil ? side : nil) {
            editing = seat
        } footer: {
            if isAutomatic, player == nil {
                Label {
                    Text(side.name)
                } icon: {
                    KingIcon(side: side, size: 16)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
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
