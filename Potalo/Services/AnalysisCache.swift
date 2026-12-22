//
//  AnalysisCache.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation

/// What is already known about each photo, so it isn't worked out again.
nonisolated struct AnalysisCache: Sendable {
    /// When each photo was last modified, as of its analysis: if it was edited since,
    /// what is known about it is out of date.
    var modificationDates: [PhotoAsset.ID: Date] = [:]
    /// Photos that went through a whole analysis. The others are new.
    var checkedIDs: Set<PhotoAsset.ID> = []

    var hashes: DuplicateScanner.KnownHashes = [:]
    var similar = SimilarPhotoScanner.Cache()
    var badShots = BadShotScanner.Cache()

    /// Forgets the photos that were deleted or edited, and returns their ids.
    /// `library`: every photo in the library now, with its modification date.
    mutating func removeOutdated(comparedTo library: [PhotoAsset.ID: Date]) -> Set<PhotoAsset.ID> {
        let outdatedIDs = Set(modificationDates.filter { library[$0.key] != $0.value }.keys)
        for id in outdatedIDs {
            modificationDates[id] = nil
            checkedIDs.remove(id)
            hashes[id] = nil
            similar.featurePrints[id] = nil
            similar.scores[id] = nil
            badShots[id] = nil
        }
        return outdatedIDs
    }
}
