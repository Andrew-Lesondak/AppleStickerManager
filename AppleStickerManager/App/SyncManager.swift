import CloudKit
import Foundation

final class SyncManager {
    func sync(snapshot: StickerLibrarySnapshot) async throws {
        guard AppConstants.isCloudSyncEnabled else { return }

        let container = CKContainer.default()
        let zone = CKRecordZone(zoneName: "StickerZone")

        // MVP: Upload metadata snapshot as one record, last-write-wins by `updatedAt` fields.
        // Sticker binary sync can be added as CKAsset per sticker record in next phase.
        let db = container.privateCloudDatabase

        let zoneOp = CKModifyRecordZonesOperation(recordZonesToSave: [zone], recordZoneIDsToDelete: [])
        zoneOp.modifyRecordZonesResultBlock = { _ in }
        db.add(zoneOp)

        let recordID = CKRecord.ID(recordName: "library", zoneID: zone.zoneID)
        let record = CKRecord(recordType: "StickerLibrary", recordID: recordID)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)

        record["payload"] = data as CKRecordValue
        record["updatedAt"] = Date() as CKRecordValue

        _ = try await db.modifyRecords(saving: [record], deleting: [])
    }

    func fetchLatestSnapshot() async throws -> StickerLibrarySnapshot? {
        guard AppConstants.isCloudSyncEnabled else { return nil }

        let container = CKContainer.default()
        let zone = CKRecordZone(zoneName: "StickerZone")

        let db = container.privateCloudDatabase
        let recordID = CKRecord.ID(recordName: "library", zoneID: zone.zoneID)

        do {
            let record = try await db.record(for: recordID)
            guard let data = record["payload"] as? Data else {
                return nil
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(StickerLibrarySnapshot.self, from: data)
        } catch {
            return nil
        }
    }
}
