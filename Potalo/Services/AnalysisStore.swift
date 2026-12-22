//
//  AnalysisStore.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation
import Photos
import SwiftData
import Vision

/// Reads and writes the `PhotoAnalysisRecord`s. An actor: it has its own queue, off the
/// main thread, and does one thing at a time.
/// Not a `@ModelActor`: that one works on the thread of whoever calls it, so calls from
/// `LibraryAnalyzer` would run on the main thread.
/// Errors are ignored on purpose: a photo that couldn't be saved is just analysed again.
actor AnalysisStore {
    /// Records made with another version are thrown away. Change the number when a photo
    /// is measured in a different way. Vision's results may also change with a new iOS.
    private static let version = "1-iOS\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)"
    /// Writing to disk for every photo would be slow: at most this many are lost.
    private static let changesPerSave = 50

    private let modelContext: ModelContext
    private var unsavedChanges = 0

    private init(container: ModelContainer) {
        modelContext = ModelContext(container)
    }

    /// `@concurrent`: opening the database reads from disk. `nil` if it can't be opened.
    @concurrent
    static func open() async -> AnalysisStore? {
        guard let folder = try? AnalysisFolder.url() else { return nil }
        let configuration = ModelConfiguration(url: folder.appending(path: "photos.store"))
        guard let container = try? ModelContainer(for: PhotoAnalysisRecord.self, configurations: configuration) else {
            return nil
        }
        return AnalysisStore(container: container)
    }

    /// Everything known so far.
    func loadCache() -> AnalysisCache {
        let version = Self.version
        try? modelContext.delete(model: PhotoAnalysisRecord.self, where: #Predicate { $0.version != version })
        try? modelContext.save()

        var cache = AnalysisCache()
        let decoder = PropertyListDecoder()
        for record in (try? modelContext.fetch(FetchDescriptor<PhotoAnalysisRecord>())) ?? [] {
            let id = record.assetID
            cache.modificationDates[id] = record.modificationDate
            if record.isChecked {
                cache.checkedIDs.insert(id)
            }
            cache.hashes[id] = record.fileHash
            cache.similar.scores[id] = record.aestheticsScore
            cache.similar.featurePrints[id] = record.featurePrint.flatMap {
                try? decoder.decode(FeaturePrintObservation.self, from: $0)
            }
            cache.badShots[id] = record.measurements.flatMap {
                try? decoder.decode(BadShotScanner.Measurements.self, from: $0)
            }
        }
        return cache
    }

    // MARK: - Saving what was just worked out

    func save(hash: Data, for asset: PHAsset) {
        update(asset) { $0.fileHash = hash }
    }

    func save(featurePrint: FeaturePrintObservation, for asset: PHAsset) {
        let data = Self.encode(featurePrint)
        update(asset) { $0.featurePrint = data }
    }

    func save(aestheticsScore: Float, for asset: PHAsset) {
        update(asset) { $0.aestheticsScore = aestheticsScore }
    }

    func save(measurements: BadShotScanner.Measurements, for asset: PHAsset) {
        let data = Self.encode(measurements)
        update(asset) { $0.measurements = data }
    }

    /// Marks the photos of a finished analysis, also those with nothing to save
    /// (screenshots, photos only in iCloud): next time they aren't new.
    func markChecked(_ photos: [PhotoAsset.ID: Date]) {
        var missing = photos
        for record in (try? modelContext.fetch(FetchDescriptor<PhotoAnalysisRecord>())) ?? []
        where missing.removeValue(forKey: record.assetID) != nil {
            record.isChecked = true
        }
        for (id, modificationDate) in missing {
            let record = PhotoAnalysisRecord(assetID: id, modificationDate: modificationDate, version: Self.version)
            record.isChecked = true
            modelContext.insert(record)
        }
        saveChanges()
    }

    func delete(_ ids: Set<PhotoAsset.ID>) {
        for id in ids {
            if let record = record(for: id) {
                modelContext.delete(record)
            }
        }
        saveChanges()
    }

    // MARK: - Helpers

    private func update(_ asset: PHAsset, change: (PhotoAnalysisRecord) -> Void) {
        let id = asset.localIdentifier
        if let record = record(for: id) {
            change(record)
        } else {
            let record = PhotoAnalysisRecord(
                assetID: id,
                modificationDate: PhotoAsset.modificationDate(of: asset),
                version: Self.version
            )
            change(record)
            modelContext.insert(record)
        }

        unsavedChanges += 1
        if unsavedChanges >= Self.changesPerSave {
            saveChanges()
        }
    }

    private func record(for id: PhotoAsset.ID) -> PhotoAnalysisRecord? {
        var descriptor = FetchDescriptor<PhotoAnalysisRecord>(predicate: #Predicate { $0.assetID == id })
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }

    private func saveChanges() {
        try? modelContext.save()
        unsavedChanges = 0
    }

    private static func encode(_ value: some Encodable) -> Data? {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return try? encoder.encode(value)
    }
}
