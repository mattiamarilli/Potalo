//
//  PhotoAsset.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// One photo in the library (a screenshot, a duplicate…): just the values the app needs,
/// not the PhotoKit object.
/// `nonisolated` + `Sendable`: it is created by the background scan and used by the UI.
nonisolated struct PhotoAsset: Identifiable, Hashable, Codable, Sendable {
    /// PhotoKit's `localIdentifier`, used to load the thumbnail and, later, to delete it.
    let id: String
    let creationDate: Date?
    let fileSize: Int64
}

// MARK: - Sample data (previews only)

extension PhotoAsset {
    static let samples: [PhotoAsset] = (0..<30).map { index in
        PhotoAsset(
            id: "sample-\(index)",
            creationDate: Calendar.current.date(byAdding: .day, value: -index * 3, to: .now),
            fileSize: 1_740_000
        )
    }
}
