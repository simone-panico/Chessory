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

    private(set) var info: BoardInfo?
    private(set) var position: Position?
    private(set) var battery: Int?

    var isConnected: Bool { state == .connected }
    var isBusy: Bool { state == .connecting || state == .disconnecting }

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

    func highlight(_ squares: LEDMask) async {
        guard let board, isConnected else { return }
        try? await board.setLEDs(squares)
    }

    func beep(hz: UInt16 = 1000, milliseconds: UInt16 = 600) async {
        guard let board, isConnected else { return }
        try? await board.beep(hz: hz, milliseconds: milliseconds)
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
            await readInfo()

            for await position in board.positions {
                self.position = position
            }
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
        info = nil
        position = nil
        connectionTask = nil
        state = .disconnected
    }

    private func readInfo() async {
        guard let board, isConnected else { return }
        do {
            info = BoardInfo(
                mcuVersion: try await board.version(.mcu),
                bleVersion: try await board.version(.ble),
                storedGames: try await board.storedGameCount()
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
