//
//  AnalysisResults.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation

/// What the analysis found, by category. Each list is newest first.
nonisolated struct AnalysisResults: Codable, Sendable {
    var screenshots: [PhotoAsset] = []
    var duplicateGroups: [PhotoGroup] = []
    var similarGroups: [PhotoGroup] = []
    var badShots: [BadShot] = []

    /// The ids of every photo in the results.
    var photoIDs: Set<PhotoAsset.ID> {
        Set(screenshots.map(\.id))
            .union(duplicateGroups.flatMap { $0.photos.map(\.id) })
            .union(similarGroups.flatMap { $0.photos.map(\.id) })
            .union(badShots.map(\.id))
    }

    /// Takes the given photos out of every category.
    mutating func remove(_ ids: Set<PhotoAsset.ID>) {
        screenshots.removeAll { ids.contains($0.id) }
        duplicateGroups = duplicateGroups.compactMap { $0.removing(ids) }
        similarGroups = similarGroups.compactMap { $0.removing(ids) }
        badShots.removeAll { ids.contains($0.id) }
    }

    /// Whether the category has nothing to show.
    func isEmpty(_ category: CategoryType) -> Bool {
        switch category {
        case .duplicates: duplicateGroups.isEmpty
        case .similarPhotos: similarGroups.isEmpty
        case .screenshots: screenshots.isEmpty
        case .badShots: badShots.isEmpty
        }
    }
}

extension AnalysisResults {
    /// The Home's rows. A category with nothing in it is left out.
    var categories: [AnalysisCategory] {
        CategoryType.allCases.filter { !isEmpty($0) }.map(summary)
    }

    private func summary(of category: CategoryType) -> AnalysisCategory {
        switch category {
        case .duplicates:
            summary(of: category, groups: duplicateGroups)
        case .similarPhotos:
            summary(of: category, groups: similarGroups)
        case .screenshots:
            summary(of: category, photos: screenshots)
        case .badShots:
            summary(of: category, photos: badShots.map(\.photo))
        }
    }

    private func summary(of category: CategoryType, groups: [PhotoGroup]) -> AnalysisCategory {
        AnalysisCategory(
            type: category,
            photoCount: groups.reduce(0) { $0 + $1.photos.count },
            groupCount: groups.count,
            dataAmount: groups.reduce(0) { $0 + $1.recoverableBytes },
            previewAssetID: groups.first?.best.id
        )
    }

    private func summary(of category: CategoryType, photos: [PhotoAsset]) -> AnalysisCategory {
        AnalysisCategory(
            type: category,
            photoCount: photos.count,
            groupCount: nil,
            dataAmount: photos.reduce(0) { $0 + $1.fileSize },
            previewAssetID: photos.first?.id
        )
    }
}
