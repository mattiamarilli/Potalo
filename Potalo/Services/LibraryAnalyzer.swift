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
    private(set) var screenshots: [PhotoAsset] = []
    /// The groups of duplicates found, newest first: the Duplicates screen shows these.
    private(set) var duplicateGroups: [PhotoGroup] = []
    /// The groups of similar photos found, newest first: the Similar Photos screen shows these.
    private(set) var similarGroups: [PhotoGroup] = []
    /// The bad shots found, newest first: the Bad Shots screen shows these.
    private(set) var badShots: [BadShot] = []

    /// SHA-256 computed so far: after a library change, files already hashed aren't read again.
    /// `@ObservationIgnored`: no view shows it, so changing it shouldn't redraw anything.
    @ObservationIgnored private var hashes: DuplicateScanner.KnownHashes = [:]
    /// Vision results computed so far: after a library change only new photos are analysed.
    @ObservationIgnored private var similarCache = SimilarPhotoScanner.Cache()
    /// Bad-shot measurements so far: after a library change only new photos are measured.
    @ObservationIgnored private var badShotCache = BadShotScanner.Cache()
    /// A scan is running; if the library changes meanwhile, one more scan runs after it.
    @ObservationIgnored private var isScanning = false
    @ObservationIgnored private var needsAnotherScan = false

    /// First analysis: shows "Analyzing your library", with its progress, while it runs.
    func analyze() async {
        await scan(showsProgress: true)
    }

    /// Keeps the results in sync with the library, also when photos change in other apps.
    /// It never returns by itself: it runs until the task that called it is cancelled.
    func observeLibraryChanges() async {
        for await _ in PhotoLibraryChanges.stream() {
            // Changes often come in bursts (e.g. iCloud sync): wait a moment so that
            // a burst becomes one update instead of many.
            try? await Task.sleep(for: .milliseconds(500))
            // Updates quietly, without going back to "Analyzing your library".
            await scan(showsProgress: false)
        }
    }

    /// Deletes the given photos (iOS asks the user to confirm first), then updates
    /// the results right away, without waiting for the scan that
    /// `observeLibraryChanges` runs after any change. If the user cancels, nothing changes.
    func deletePhotos(_ ids: Set<PhotoAsset.ID>) async throws {
        let result = try await PhotoDeleter.delete(assetIDs: ids)
        guard result == .deleted else { return }

        screenshots.removeAll { ids.contains($0.id) }
        duplicateGroups = duplicateGroups.compactMap { $0.removing(ids) }
        similarGroups = similarGroups.compactMap { $0.removing(ids) }
        badShots.removeAll { ids.contains($0.id) }
        rebuildCategories()
        if case .completed(let totalCount, _) = analysis.status {
            analysis.status = .completed(totalCount: totalCount - ids.count, lastUpdate: .now)
        }
    }

    // MARK: - Scanning

    /// Runs one scan at a time: a call that arrives during a scan just asks for
    /// another round when the current one ends (so no change is missed).
    private func scan(showsProgress: Bool) async {
        if isScanning {
            needsAnotherScan = true
            return
        }
        isScanning = true
        defer { isScanning = false }

        repeat {
            needsAnotherScan = false
            await scanLibrary(showsProgress: showsProgress)
        } while needsAnotherScan && !Task.isCancelled
    }

    private func scanLibrary(showsProgress: Bool) async {
        let photoCount = await Self.countLibraryPhotos()
        guard photoCount > 0 else {
            screenshots = []
            duplicateGroups = []
            similarGroups = []
            badShots = []
            rebuildCategories()
            analysis.status = .emptyLibrary
            return
        }
        if showsProgress {
            // `analysis` is a struct: changing one property is a write to `analysis`,
            // so @Observable sees it and the Home redraws.
            analysis.status = .inProgress(analysedCount: 0, totalCount: photoCount)
        }

        // Screenshots and duplicates are quick: they show up first.
        screenshots = await ScreenshotScanner.scan()
        rebuildCategories()

        let duplicates = await DuplicateScanner.scan(knownHashes: hashes)
        // A cancelled scan stopped half way: keep the previous results.
        guard !Task.isCancelled else { return }
        hashes = duplicates.hashes
        duplicateGroups = duplicates.groups
        rebuildCategories()

        // Similar photos and bad shots are the slow parts: each looks at every photo
        // that isn't a screenshot, so each counts for half of those in the progress.
        // Screenshots count as already checked.
        let screenshotCount = screenshots.count
        let halfOfTheOthers = (photoCount - screenshotCount) / 2

        // The copies in Duplicates are left out: their space is already counted there.
        let duplicateCopies = Set(duplicateGroups.flatMap { $0.others.map(\.id) })
        let similar = await SimilarPhotoScanner.scan(
            excluding: duplicateCopies,
            cache: similarCache,
            onProgress: progressHandler(showsProgress, photoCount: photoCount, alreadyChecked: screenshotCount)
        )
        guard !Task.isCancelled else { return }
        similarCache = similar.cache
        similarGroups = similar.groups
        rebuildCategories()

        // Photos already suggested for deletion (duplicate copies, similar shots that
        // aren't the best) are left out, so the same space isn't counted twice.
        let similarOthers = similarGroups.flatMap { $0.others.map(\.id) }
        let badShotScan = await BadShotScanner.scan(
            excluding: duplicateCopies.union(similarOthers),
            cache: badShotCache,
            onProgress: progressHandler(
                showsProgress,
                photoCount: photoCount,
                alreadyChecked: screenshotCount + halfOfTheOthers
            )
        )
        guard !Task.isCancelled else { return }

        // No `await` between these lines: the UI never sees one without the others.
        badShotCache = badShotScan.cache
        badShots = badShotScan.badShots
        rebuildCategories()
        analysis.status = .completed(totalCount: photoCount, lastUpdate: .now)
    }

    /// The progress callback for one of the slow scans: each photo it checks counts
    /// as half a photo, on top of `alreadyChecked`. `nil` (no progress) for quiet updates.
    private func progressHandler(
        _ showsProgress: Bool,
        photoCount: Int,
        alreadyChecked: Int
    ) -> (@MainActor @Sendable (Int) -> Void)? {
        guard showsProgress else { return nil }
        return { [weak self] checked in
            self?.analysis.status = .inProgress(
                analysedCount: alreadyChecked + checked / 2,
                totalCount: photoCount
            )
        }
    }

    /// Rebuilds the Home's categories from the current results.
    /// A category with nothing in it is left out.
    private func rebuildCategories() {
        var categories: [AnalysisCategory] = []
        if !duplicateGroups.isEmpty {
            categories.append(
                AnalysisCategory(
                    type: .duplicates,
                    photoCount: duplicateGroups.reduce(0) { $0 + $1.photos.count },
                    groupCount: duplicateGroups.count,
                    dataAmount: duplicateGroups.reduce(0) { $0 + $1.recoverableBytes },
                    previewAssetID: duplicateGroups.first?.best.id
                )
            )
        }
        if !screenshots.isEmpty {
            categories.append(
                AnalysisCategory(
                    type: .screenshots,
                    photoCount: screenshots.count,
                    groupCount: nil,
                    dataAmount: screenshots.reduce(0) { $0 + $1.fileSize },
                    previewAssetID: screenshots.first?.id
                )
            )
        }
        if !similarGroups.isEmpty {
            categories.append(
                AnalysisCategory(
                    type: .similarPhotos,
                    photoCount: similarGroups.reduce(0) { $0 + $1.photos.count },
                    groupCount: similarGroups.count,
                    dataAmount: similarGroups.reduce(0) { $0 + $1.recoverableBytes },
                    previewAssetID: similarGroups.first?.best.id
                )
            )
        }
        if !badShots.isEmpty {
            categories.append(
                AnalysisCategory(
                    type: .badShots,
                    photoCount: badShots.count,
                    groupCount: nil,
                    dataAmount: badShots.reduce(0) { $0 + $1.photo.fileSize },
                    previewAssetID: badShots.first?.id
                )
            )
        }
        analysis.analysisCategories = categories
    }

    @concurrent
    private nonisolated static func countLibraryPhotos() async -> Int {
        PHAsset.fetchAssets(with: .image, options: nil).count
    }
}
