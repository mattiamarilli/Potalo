//
//  LibraryAnalyzer.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Observation
import Photos

/// Runs the analysis of the photo library and publishes the result.
/// `@Observable`: views that read `analysis` redraw by themselves when it changes.
@Observable
final class LibraryAnalyzer {
    private(set) var analysis = LibraryAnalysis(
        status: .inProgress(analysedCount: 0, totalCount: 0),
        analysisCategories: []
    )
    /// The screenshots found, newest first: the Screenshots screen shows these.
    private(set) var screenshots: [ScreenshotAsset] = []

    func analyze() async {
        let photoCount = await Self.countLibraryPhotos()
        guard photoCount > 0 else {
            screenshots = []
            analysis.analysisCategories = []
            analysis.status = .emptyLibrary
            return
        }

        // `analysis` is a struct: changing one property is a write to `analysis`,
        // so @Observable sees it and the Home redraws.
        analysis.status = .inProgress(analysedCount: 0, totalCount: photoCount)

        // Only Screenshots for now: the other categories appear once they are implemented.
        let foundScreenshots = await ScreenshotScanner.scan()
        var categories: [AnalysisCategory] = []
        if !foundScreenshots.isEmpty {
            categories.append(
                AnalysisCategory(
                    type: .screenshots,
                    photoCount: foundScreenshots.count,
                    groupCount: nil,
                    dataAmount: foundScreenshots.reduce(0) { $0 + $1.fileSize },
                    previewAssetID: foundScreenshots.first?.id
                )
            )
        }

        // No `await` between these lines: the UI never sees one without the others.
        screenshots = foundScreenshots
        analysis.analysisCategories = categories
        analysis.status = .completed(totalCount: photoCount, lastUpdate: .now)
    }

    @concurrent
    private nonisolated static func countLibraryPhotos() async -> Int {
        PHAsset.fetchAssets(with: .image, options: nil).count
    }
}
