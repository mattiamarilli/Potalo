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
    /// The user's choices, edited in Settings. After a change, call `settingsDidChange`.
    var settings = AnalysisSettings.load()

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
    /// Whether that next scan shows its progress in the Home.
    @ObservationIgnored private var nextScanShowsProgress = false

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
            if settings.analyzesNewPhotosAutomatically {
                // Updates quietly, without going back to "Analyzing your library".
                await scan(showsProgress: false)
            } else {
                // No analysis, but photos deleted in other apps must not stay in the results.
                await removeMissingPhotos()
            }
        }
    }

    /// Applies new settings: hides the categories turned off at once, then updates the
    /// results. It's quick for what was already analysed, thanks to the caches.
    func settingsDidChange(from oldSettings: AnalysisSettings) async {
        rebuildCategories()

        var oldWithoutAutomatic = oldSettings
        oldWithoutAutomatic.analyzesNewPhotosAutomatically = settings.analyzesNewPhotosAutomatically
        let onlyAutomaticChanged = oldWithoutAutomatic == settings
        if onlyAutomaticChanged && !settings.analyzesNewPhotosAutomatically { return }

        // A category turned on may need a full analysis: show the progress.
        let hasNewCategory = !settings.enabledCategories.isSubset(of: oldSettings.enabledCategories)
        await scan(showsProgress: hasNewCategory)
    }

    /// Deletes the given photos (iOS asks the user to confirm first), then updates
    /// the results right away, without waiting for the scan that
    /// `observeLibraryChanges` runs after any change. If the user cancels, nothing changes.
    func deletePhotos(_ ids: Set<PhotoAsset.ID>) async throws {
        let result = try await PhotoDeleter.delete(assetIDs: ids)
        guard result == .deleted else { return }
        removeFromResults(ids)
    }

    /// Takes out of the results the photos that are no longer in the library.
    private func removeMissingPhotos() async {
        let shownPhotos =
            screenshots + duplicateGroups.flatMap(\.photos) + similarGroups.flatMap(\.photos) + badShots.map(\.photo)
        let shownIDs = Set(shownPhotos.map(\.id))
        let missingIDs = shownIDs.subtracting(await Self.existingIDs(among: shownIDs))
        if !missingIDs.isEmpty {
            removeFromResults(missingIDs)
        }
    }

    private func removeFromResults(_ ids: Set<PhotoAsset.ID>) {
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
            nextScanShowsProgress = nextScanShowsProgress || showsProgress
            return
        }
        isScanning = true
        defer { isScanning = false }

        nextScanShowsProgress = showsProgress
        repeat {
            let showsProgress = nextScanShowsProgress
            needsAnotherScan = false
            nextScanShowsProgress = false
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

        // The settings as they are now: if they change meanwhile, another scan follows.
        let settings = settings

        // Screenshots and duplicates are quick: they show up first.
        screenshots = settings.enabledCategories.contains(.screenshots) ? await ScreenshotScanner.scan() : []
        rebuildCategories()

        if settings.enabledCategories.contains(.duplicates) {
            let duplicates = await DuplicateScanner.scan(knownHashes: hashes)
            // A cancelled scan stopped half way: keep the previous results.
            guard !Task.isCancelled else { return }
            hashes = duplicates.hashes
            duplicateGroups = duplicates.groups
        } else {
            duplicateGroups = []
        }
        rebuildCategories()

        await scanSlowCategories(settings: settings, showsProgress: showsProgress, photoCount: photoCount)
        guard !Task.isCancelled else { return }
        analysis.status = .completed(totalCount: photoCount, lastUpdate: .now)
    }

    /// Similar photos and bad shots: each looks at every photo that isn't a screenshot,
    /// so when both are on each counts for half of those in the progress.
    /// Screenshots count as already checked.
    private func scanSlowCategories(settings: AnalysisSettings, showsProgress: Bool, photoCount: Int) async {
        let findsSimilarPhotos = settings.enabledCategories.contains(.similarPhotos)
        let findsBadShots = settings.enabledCategories.contains(.badShots)
        let scansPerPhoto = findsSimilarPhotos && findsBadShots ? 2 : 1
        let screenshotCount = screenshots.count

        // The copies in Duplicates are left out: their space is already counted there.
        let duplicateCopies = Set(duplicateGroups.flatMap { $0.others.map(\.id) })
        if findsSimilarPhotos {
            let similar = await SimilarPhotoScanner.scan(
                excluding: duplicateCopies,
                maxDistance: settings.similarPhotosSensitivity.maxDistance,
                cache: similarCache,
                onProgress: showsProgress
                    ? progressHandler(photoCount: photoCount, alreadyChecked: screenshotCount, scansPerPhoto: scansPerPhoto)
                    : nil
            )
            guard !Task.isCancelled else { return }
            similarCache = similar.cache
            similarGroups = similar.groups
        } else {
            similarGroups = []
        }
        rebuildCategories()

        if findsBadShots {
            // Photos already suggested for deletion (duplicate copies, similar shots that
            // aren't the best) are left out, so the same space isn't counted twice.
            let similarOthers = similarGroups.flatMap { $0.others.map(\.id) }
            let checkedBySimilar = findsSimilarPhotos ? (photoCount - screenshotCount) / scansPerPhoto : 0
            let badShotScan = await BadShotScanner.scan(
                excluding: duplicateCopies.union(similarOthers),
                cache: badShotCache,
                onProgress: showsProgress
                    ? progressHandler(
                        photoCount: photoCount,
                        alreadyChecked: screenshotCount + checkedBySimilar,
                        scansPerPhoto: scansPerPhoto
                    )
                    : nil
            )
            guard !Task.isCancelled else { return }
            badShotCache = badShotScan.cache
            badShots = badShotScan.badShots
        } else {
            badShots = []
        }
        rebuildCategories()
    }

    /// The progress callback for one of the slow scans: each photo it checks counts as
    /// 1 / `scansPerPhoto`, on top of `alreadyChecked`.
    private func progressHandler(
        photoCount: Int,
        alreadyChecked: Int,
        scansPerPhoto: Int
    ) -> @MainActor @Sendable (Int) -> Void {
        { [weak self] checked in
            self?.analysis.status = .inProgress(
                analysedCount: alreadyChecked + checked / scansPerPhoto,
                totalCount: photoCount
            )
        }
    }

    /// Rebuilds the Home's categories from the current results.
    /// A category with nothing in it, or turned off in Settings, is left out.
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
        // A category just turned off disappears at once, before the next scan.
        analysis.analysisCategories = categories.filter { settings.enabledCategories.contains($0.type) }
    }

    @concurrent
    private nonisolated static func existingIDs(among ids: Set<PhotoAsset.ID>) async -> Set<PhotoAsset.ID> {
        var existingIDs: Set<PhotoAsset.ID> = []
        PHAsset.fetchAssets(withLocalIdentifiers: Array(ids), options: nil).enumerateObjects { asset, _, _ in
            existingIDs.insert(asset.localIdentifier)
        }
        return existingIDs
    }

    @concurrent
    private nonisolated static func countLibraryPhotos() async -> Int {
        PHAsset.fetchAssets(with: .image, options: nil).count
    }
}
