//
//  PhotoGroup.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// Photos that belong together: exact copies (Duplicates) or shots of the same scene
/// (Similar Photos). The first one is the best: the one Potalo suggests keeping.
nonisolated struct PhotoGroup: Identifiable, Codable, Sendable {
    /// Best first. Always at least 2 photos.
    let photos: [PhotoAsset]

    var id: PhotoAsset.ID { best.id }
    var best: PhotoAsset { photos[0] }
    /// All but the best: selected for deletion by default.
    var others: ArraySlice<PhotoAsset> { photos.dropFirst() }

    /// Space freed by deleting the others and keeping the best one.
    var recoverableBytes: Int64 {
        others.reduce(0) { $0 + $1.fileSize }
    }

    /// The same group without the given photos, or `nil` if fewer than 2 are left
    /// (a single photo is no longer a group).
    func removing(_ ids: Set<PhotoAsset.ID>) -> PhotoGroup? {
        let remaining = photos.filter { !ids.contains($0.id) }
        return remaining.count > 1 ? PhotoGroup(photos: remaining) : nil
    }
}

// MARK: - Sample data (previews only)

extension PhotoGroup {
    /// 10 groups of 3 photos.
    static let samples: [PhotoGroup] = stride(from: 0, to: 30, by: 3).map { start in
        PhotoGroup(photos: Array(PhotoAsset.samples[start..<start + 3]))
    }
}
