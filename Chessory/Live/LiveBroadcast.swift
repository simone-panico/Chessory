import CloudKit
import Foundation

final class LiveBroadcast {
    private static let onAirKey = "liveOnAir"

    private var pending: LiveSnapshot?
    private var isSending = false
    private var isOnAir = UserDefaults.standard.bool(forKey: LiveBroadcast.onAirKey) {
        didSet {
            if isOnAir != oldValue {
                UserDefaults.standard.set(isOnAir, forKey: Self.onAirKey)
            }
        }
    }

    func publish(_ snapshot: LiveSnapshot) {
        guard !snapshot.isIdle || isOnAir else { return }
        isOnAir = !snapshot.isIdle
        pending = snapshot
        guard !isSending else { return }
        isSending = true
        Task {
            var delay = Duration.seconds(2)
            while let next = pending {
                pending = nil
                if await send(next) {
                    delay = .seconds(2)
                } else if pending == nil {
                    pending = next
                    try? await Task.sleep(for: delay)
                    delay = min(delay * 2, .seconds(60))
                }
            }
            isSending = false
        }
    }

    private func send(_ snapshot: LiveSnapshot) async -> Bool {
        let record = CKRecord(recordType: LiveSnapshot.recordType, recordID: CKRecord.ID(livePlayer: snapshot.playerID))
        snapshot.write(to: record)
        let saved = try? await CKContainer.default().publicCloudDatabase
            .modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
            .saveResults[record.recordID]?
            .get()
        return saved != nil
    }
}
