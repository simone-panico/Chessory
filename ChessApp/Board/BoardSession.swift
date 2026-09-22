import ChessnutKit
import Foundation
import Observation

@MainActor
@Observable
final class BoardSession {
    @ObservationIgnored private var connectionTask: Task<Void, Never>?
    @ObservationIgnored private var board: ChessBoard?
    private enum State {
        case disconnected, connecting, connected, disconnecting
    }

    private var state = State.disconnected
    private(set) var errorMessage: String?

    private(set) var battery: Int?

    var isConnected: Bool { state == .connected }
    var isBusy: Bool { state == .connecting || state == .disconnecting }

    var status: String {
        switch state {
        case .disconnected: "Not connected"
        case .connecting: "Searching for your board…"
        case .connected: "Connected"
        case .disconnecting: "Disconnecting…"
        }
    }

    func connect() {
        guard state == .disconnected else { return }
        state = .connecting
        errorMessage = nil

        connectionTask = Task {
            await run()
        }
    }

    func disconnect() {
        guard state == .connected || state == .connecting else { return }
        state = .disconnecting
        connectionTask?.cancel()
    }

    func readBattery() async {
        guard let board, isConnected else { return }
        do {
            battery = try await board.battery()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func run() async {
        let board = ChessBoard(transport: BLETransport())
        self.board = board
        do {
            try Task.checkCancellation()
            try await board.connect()
            try Task.checkCancellation()
            state = .connected
            await readBattery()

            for await _ in board.positions {}
            if !Task.isCancelled {
                errorMessage = BoardError.disconnected.localizedDescription
            }
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
            }
        }

        state = .disconnecting
        await board.disconnect()
        self.board = nil
        battery = nil
        connectionTask = nil
        state = .disconnected
    }
}
