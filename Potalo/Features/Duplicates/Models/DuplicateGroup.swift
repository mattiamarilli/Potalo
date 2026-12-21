//
//  DuplicateGroup.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// Photos with identical files (exact copies). The first one is the oldest, the original:
/// the one Potalo suggests keeping.
nonisolated struct DuplicateGroup: Identifiable, Sendable {
    /// Best first. Always at least 2 photos.
    let photos: [PhotoAsset]

    var id: PhotoAsset.ID { best.id }
    var best: PhotoAsset { photos[0] }
    /// The copies: selected for deletion by default.
    var copies: ArraySlice<PhotoAsset> { photos.dropFirst() }

    /// Space freed by deleting the copies and keeping the best one.
    var recoverableBytes: Int64 {
        copies.reduce(0) { $0 + $1.fileSize }
    }

    /// The same group without the given photos, or `nil` if fewer than 2 are left
    /// (a single photo is no longer a duplicate).
    func removing(_ ids: Set<PhotoAsset.ID>) -> DuplicateGroup? {
        let remaining = photos.filter { !ids.contains($0.id) }
        return remaining.count > 1 ? DuplicateGroup(photos: remaining) : nil
    }
}

// MARK: - Sample data (previews only)

extension DuplicateGroup {
    /// 10 groups of 3 photos.
    static let samples: [DuplicateGroup] = stride(from: 0, to: 30, by: 3).map { start in
        DuplicateGroup(photos: Array(PhotoAsset.samples[start..<start + 3]))
    }
}
