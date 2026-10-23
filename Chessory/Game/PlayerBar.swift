import ChessnutProtocol
import ChessRules
import SwiftUI

struct PlayerBar: View {
    @Environment(GameRecorder.self) private var recorder
    let side: PieceColor

    private var clock: ChessClock { recorder.clock }

    var body: some View {
        let players = recorder.players
        HStack(spacing: 10) {
            if let player = players[side] {
                PlayerAvatar(player: player, size: 36, side: side)
            } else {
                Image(Piece(color: side, kind: .king).assetName)
                    .resizable()
                    .frame(width: 36, height: 36)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(players.name(of: side))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                material(in: recorder.game.state.position)
            }
            Spacer(minLength: 8)
            TimelineView(.animation(minimumInterval: 0.1, paused: !clock.isRunning)) { _ in
                time(clock.remaining(for: side))
            }
        }
        .padding(.horizontal)
        .frame(height: 60)
    }

    private func material(in position: Position) -> some View {
        let advantage = position.material(of: side) - position.material(of: side.opponent)
        return HStack(spacing: 4) {
            ForEach(position.captured(side.opponent), id: \.piece) { group in
                HStack(spacing: -9) {
                    ForEach(0..<group.count, id: \.self) { _ in
                        Image(group.piece.assetName)
                            .resizable()
                            .frame(width: 16, height: 16)
                    }
                }
            }
            if advantage > 0 {
                Text("+\(advantage)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 16)
    }

    private func time(_ remaining: Duration) -> some View {
        let highlight: Color? = switch clock.phase {
        case .running(side): remaining < ChessClock.lowTimeThreshold ? .red : .accentColor
        default: nil
        }
        return Text(remaining.clockText)
            .font(.system(.title3, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(highlight == nil ? Color.primary : .white)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(highlight ?? Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
            .animation(.snappy, value: highlight)
    }
}

private extension Position {
    func count(of piece: Piece) -> Int {
        pieces.count { $0 == piece }
    }

    func material(of color: PieceColor) -> Int {
        pieces.compactMap { $0 }.filter { $0.color == color && $0.kind != .king }.map(\.kind.value).reduce(0, +)
    }

    func captured(_ color: PieceColor) -> [(piece: Piece, count: Int)] {
        [PieceKind.pawn, .knight, .bishop, .rook, .queen].compactMap { kind in
            let piece = Piece(color: color, kind: kind)
            let missing = Position.standard.count(of: piece) - count(of: piece)
            return missing > 0 ? (piece, missing) : nil
        }
    }
}
