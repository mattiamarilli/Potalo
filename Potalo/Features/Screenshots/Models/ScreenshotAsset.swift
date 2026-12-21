//
//  ScreenshotAsset.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// One screenshot in the library: just the values the app needs, not the PhotoKit object.
/// `nonisolated` + `Sendable`: it is created by the background scan and used by the UI.
nonisolated struct ScreenshotAsset: Identifiable, Hashable, Sendable {
    /// PhotoKit's `localIdentifier`, used to load the thumbnail and, later, to delete it.
    let id: String
    let creationDate: Date?
    let fileSize: Int64
}

// MARK: - Sample data (previews only)

extension ScreenshotAsset {
    static let samples: [ScreenshotAsset] = (0..<30).map { index in
        ScreenshotAsset(
            id: "sample-\(index)",
            creationDate: Calendar.current.date(byAdding: .day, value: -index * 3, to: .now),
            fileSize: 1_740_000
        )
    }
}
