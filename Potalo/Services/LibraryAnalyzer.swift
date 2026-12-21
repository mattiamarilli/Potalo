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

    /// First analysis: shows "Analyzing your library" while it runs.
    func analyze() async {
        let photoCount = await Self.countLibraryPhotos()
        if photoCount > 0 {
            // `analysis` is a struct: changing one property is a write to `analysis`,
            // so @Observable sees it and the Home redraws.
            analysis.status = .inProgress(analysedCount: 0, totalCount: photoCount)
        }
        await updateResults(photoCount: photoCount)
    }

    /// Keeps the results in sync with the library, also when photos change in other apps.
    /// It never returns by itself: it runs until the task that called it is cancelled.
    func observeLibraryChanges() async {
        for await _ in PhotoLibraryChanges.stream() {
            // Changes often come in bursts (e.g. iCloud sync): wait a moment so that
            // a burst becomes one update instead of many.
            try? await Task.sleep(for: .milliseconds(500))
            // Updates quietly, without going back to "Analyzing your library".
            await updateResults(photoCount: Self.countLibraryPhotos())
        }
    }

    /// Scans the library and publishes the results.
    private func updateResults(photoCount: Int) async {
        // Only Screenshots for now: the other categories appear once they are implemented.
        var foundScreenshots: [ScreenshotAsset] = []
        if photoCount > 0 {
            foundScreenshots = await ScreenshotScanner.scan()
        }

        // No `await` between these lines: the UI never sees one without the other.
        setScreenshots(foundScreenshots)
        analysis.status = photoCount > 0
            ? .completed(totalCount: photoCount, lastUpdate: .now)
            : .emptyLibrary
    }

    /// Deletes the given screenshots (iOS asks the user to confirm first),
    /// then updates the results right away, without waiting for the library scan
    /// that `observeLibraryChanges` runs after any change.
    /// If the user cancels, nothing changes.
    func deleteScreenshots(_ ids: Set<ScreenshotAsset.ID>) async throws {
        let result = try await PhotoDeleter.delete(assetIDs: ids)
        guard result == .deleted else { return }

        setScreenshots(screenshots.filter { !ids.contains($0.id) })
        if case .completed(let totalCount, _) = analysis.status {
            analysis.status = .completed(totalCount: totalCount - ids.count, lastUpdate: .now)
        }
    }

    /// Stores the screenshots and rebuilds the Screenshots category from them
    /// (no category when there are none, so the Home shows "Nothing Found").
    private func setScreenshots(_ newScreenshots: [ScreenshotAsset]) {
        screenshots = newScreenshots
        analysis.analysisCategories.removeAll { $0.type == .screenshots }
        if !newScreenshots.isEmpty {
            analysis.analysisCategories.append(
                AnalysisCategory(
                    type: .screenshots,
                    photoCount: newScreenshots.count,
                    groupCount: nil,
                    dataAmount: newScreenshots.reduce(0) { $0 + $1.fileSize },
                    previewAssetID: newScreenshots.first?.id
                )
            )
        }
    }

    @concurrent
    private nonisolated static func countLibraryPhotos() async -> Int {
        PHAsset.fetchAssets(with: .image, options: nil).count
    }
}
