//
//  PhotoAnalysisRecord.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation
import SwiftData

/// What was worked out about one photo, saved with SwiftData: one row per photo.
/// `nonisolated`: `AnalysisStore` uses it off the main thread.
@Model
nonisolated final class PhotoAnalysisRecord {
    @Attribute(.unique) var assetID: String
    var modificationDate: Date
    /// See `AnalysisStore.version`.
    var version: String
    /// The photo went through a whole analysis, not just some of its steps.
    var isChecked = false

    /// SHA-256 of the file (Duplicates).
    var fileHash: Data?
    /// Vision's feature print, encoded (Similar Photos).
    var featurePrint: Data?
    /// Vision's aesthetics score, only for photos in a group (Similar Photos).
    var aestheticsScore: Float?
    /// `BadShotScanner.Measurements`, encoded.
    var measurements: Data?

    init(assetID: String, modificationDate: Date, version: String) {
        self.assetID = assetID
        self.modificationDate = modificationDate
        self.version = version
    }
}
