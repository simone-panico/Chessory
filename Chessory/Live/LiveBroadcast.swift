import CloudKit

final class LiveBroadcast {
    private var pending: LiveSnapshot?
    private var isSending = false
    private var isOnAir = false

    func publish(_ snapshot: LiveSnapshot) {
        guard !snapshot.isIdle || isOnAir else { return }
        isOnAir = !snapshot.isIdle
        pending = snapshot
        guard !isSending else { return }
        isSending = true
        Task {
            while let next = pending {
                pending = nil
                await send(next)
            }
            isSending = false
        }
    }

    private func send(_ snapshot: LiveSnapshot) async {
        let record = CKRecord(recordType: LiveSnapshot.recordType, recordID: CKRecord.ID(livePlayer: snapshot.playerID))
        snapshot.write(to: record)
        _ = try? await CKContainer.default().publicCloudDatabase.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
    }
}
