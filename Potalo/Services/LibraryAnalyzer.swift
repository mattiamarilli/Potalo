//
//  LibraryAnalyzer.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Observation
import Photos

/// Runs the analysis of the photo library and publishes the result.
/// `@Observable`: views that read `analysis` redraw by themselves when it changes.
///
/// Everything is saved on disk: the results (`SavedResults`) are shown at once when the
/// app is opened again, and what is known about each photo (`AnalysisStore`) means only
/// new and edited photos are analysed.
@Observable
final class LibraryAnalyzer {
    private(set) var analysis = LibraryAnalysis(
        status: .inProgress(analysedCount: 0, totalCount: 0),
        analysisCategories: []
    )
    /// The photos found: the category screens show these.
    private(set) var results = AnalysisResults()
    /// The user's choices, edited in Settings. After a change, call `settingsDidChange`.
    var settings = AnalysisSettings.load()

    /// The last finished analysis, as saved on disk. `nil` until there is one.
    /// `@ObservationIgnored`: no view shows it, so changing it shouldn't redraw anything.
    @ObservationIgnored private var lastAnalysis: SavedResults?
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    /// What is known about each photo. `nil` until the first scan needs it.
    @ObservationIgnored private var cache: AnalysisCache?
    @ObservationIgnored private var store: AnalysisStore?

    /// A scan is running; if the library changes meanwhile, one more scan runs after it.
    @ObservationIgnored private var isScanning = false
    @ObservationIgnored private var needsAnotherScan = false
    /// Whether that next scan is a full one (see `scan`).
    @ObservationIgnored private var isNextScanFull = false

    /// What one scan works with.
    private struct Scan {
        /// The settings when it started: if they change meanwhile, another scan follows.
        let settings: AnalysisSettings
        /// The Home shows "Analyzing your library" instead of "Checking new photos".
        let isFull: Bool
        /// Every photo in the library, with its modification date.
        let library: [PhotoAsset.ID: Date]
        /// Photos added or edited since the last analysis.
        let newIDs: Set<PhotoAsset.ID>
    }

    /// The Home's progress is updated every this many photos in a full scan.
    private static let photosPerProgressUpdate = 20

    init() {
        guard let saved = SavedResults.load() else { return }
        lastAnalysis = saved
        results = saved.results
        updateCategories()
        analysis.status =
            saved.photoCount > 0
            ? .completed(totalCount: saved.photoCount, lastUpdate: saved.lastUpdate)
            : .emptyLibrary
    }

    /// When the app is opened: a full analysis the first time (or if it never finished),
    /// then only if something changed since the last one.
    func analyze() async {
        guard let lastAnalysis, settings.enabledCategories.isSubset(of: lastAnalysis.settings.enabledCategories) else {
            await scan(isFull: true)
            return
        }
        let hasNewSettings = !settings.findsTheSame(as: lastAnalysis.settings)
        if hasNewSettings {
            await scan(isFull: false)
        } else if await PhotoLibraryHistory.hasChanged(since: lastAnalysis.changeToken) {
            await scan(isFull: false)
        }
    }

    /// Keeps the results in sync with the library, also when photos change in other apps.
    /// It never returns by itself: it runs until the task that called it is cancelled.
    func observeLibraryChanges() async {
        for await _ in PhotoLibraryChanges.stream() {
            // Changes often come in bursts (e.g. iCloud sync): wait a moment so that
            // a burst becomes one update instead of many.
            try? await Task.sleep(for: .milliseconds(500))
            if settings.analyzesNewPhotosAutomatically {
                await scan(isFull: false)
            } else {
                // No analysis, but photos deleted in other apps must not stay in the results.
                await removeMissingPhotos()
            }
        }
    }

    /// Applies new settings: hides the categories turned off at once, then updates the
    /// results. It's quick for what was already analysed, thanks to the cache.
    func settingsDidChange(from oldSettings: AnalysisSettings) async {
        updateCategories()

        let turnedAutomaticOn =
            settings.analyzesNewPhotosAutomatically && !oldSettings.analyzesNewPhotosAutomatically
        guard turnedAutomaticOn || !settings.findsTheSame(as: oldSettings) else { return }

        // A category turned on may need a full analysis.
        await scan(isFull: !settings.enabledCategories.isSubset(of: oldSettings.enabledCategories))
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
        let library = await Self.fetchLibrary()
        let missingIDs = results.photoIDs.filter { library[$0] == nil }
        if !missingIDs.isEmpty {
            removeFromResults(missingIDs)
        }
    }

    private func removeFromResults(_ ids: Set<PhotoAsset.ID>) {
        results.remove(ids)
        updateCategories()
        if case .completed(let totalCount, _) = analysis.status {
            analysis.status = .completed(totalCount: totalCount - ids.count, lastUpdate: .now)
        }
        // The saved change token stays the old one: the next launch checks the library again.
        if var lastAnalysis {
            lastAnalysis.results.remove(ids)
            lastAnalysis.photoCount -= ids.count
            save(lastAnalysis)
        }
    }

    // MARK: - Scanning

    /// Runs one scan at a time: a call that arrives during a scan just asks for
    /// another round when the current one ends (so no change is missed).
    ///
    /// A full scan shows "Analyzing your library" in the Home; the others leave the
    /// results in place and show "Checking new photos", if there are any.
    private func scan(isFull: Bool) async {
        if isScanning {
            needsAnotherScan = true
            isNextScanFull = isNextScanFull || isFull
            return
        }
        isScanning = true
        defer { isScanning = false }

        isNextScanFull = isFull
        repeat {
            let isFull = isNextScanFull
            needsAnotherScan = false
            isNextScanFull = false
            await scanLibrary(isFull: isFull)
        } while needsAnotherScan && !Task.isCancelled
    }

    private func scanLibrary(isFull: Bool) async {
        // Taken before reading the library: a change made meanwhile is seen next time.
        let changeToken = PhotoLibraryHistory.currentToken()
        let library = await Self.fetchLibrary()
        guard !library.isEmpty else {
            finish(library: library, settings: settings, changeToken: changeToken)
            return
        }

        var cache = await loadCache()
        await store?.delete(cache.removeOutdated(comparedTo: library))

        var hasNoResultsYet = isFull
        if case .emptyLibrary = analysis.status { hasNoResultsYet = true }
        let scan = Scan(
            settings: settings,
            isFull: hasNoResultsYet,
            library: library,
            newIDs: Set(library.keys).subtracting(cache.checkedIDs)
        )
        showStart(of: scan)

        // Screenshots and duplicates are quick: they show up first.
        results.screenshots = scan.settings.enabledCategories.contains(.screenshots) ? await ScreenshotScanner.scan() : []
        updateCategories()

        if scan.settings.enabledCategories.contains(.duplicates) {
            let duplicates = await DuplicateScanner.scan(knownHashes: cache.hashes, store: store)
            // A cancelled scan stopped half way: keep the previous results.
            guard !Task.isCancelled else { return }
            cache.hashes = duplicates.hashes
            results.duplicateGroups = duplicates.groups
        } else {
            results.duplicateGroups = []
        }
        updateCategories()

        await scanSlowCategories(scan, cache: &cache)
        guard !Task.isCancelled else { return }

        cache.modificationDates = library
        cache.checkedIDs = Set(library.keys)
        self.cache = cache
        await store?.markChecked(library)

        if !scan.isFull && !scan.newIDs.isEmpty {
            analysis.newPhotoCount = scan.newIDs.count
        }
        finish(library: library, settings: scan.settings, changeToken: changeToken)
    }

    /// Similar photos and bad shots: each looks at every photo that isn't a screenshot,
    /// so when both are on each counts for half of those in the progress.
    /// Screenshots count as already checked.
    private func scanSlowCategories(_ scan: Scan, cache: inout AnalysisCache) async {
        let findsSimilarPhotos = scan.settings.enabledCategories.contains(.similarPhotos)
        let findsBadShots = scan.settings.enabledCategories.contains(.badShots)
        let scansPerPhoto = findsSimilarPhotos && findsBadShots ? 2 : 1

        // The copies in Duplicates are left out: their space is already counted there.
        let duplicateCopies = Set(results.duplicateGroups.flatMap { $0.others.map(\.id) })
        if findsSimilarPhotos {
            let similar = await SimilarPhotoScanner.scan(
                excluding: duplicateCopies,
                maxDistance: scan.settings.similarPhotosSensitivity.maxDistance,
                cache: cache.similar,
                store: store,
                onProgress: progressHandler(for: scan, scansPerPhoto: scansPerPhoto, isSecondScan: false)
            )
            guard !Task.isCancelled else { return }
            cache.similar = similar.cache
            results.similarGroups = similar.groups
        } else {
            results.similarGroups = []
        }
        updateCategories()

        if findsBadShots {
            // Photos already suggested for deletion (duplicate copies, similar shots that
            // aren't the best) are left out, so the same space isn't counted twice.
            let similarOthers = results.similarGroups.flatMap { $0.others.map(\.id) }
            let badShotScan = await BadShotScanner.scan(
                excluding: duplicateCopies.union(similarOthers),
                cache: cache.badShots,
                store: store,
                onProgress: progressHandler(for: scan, scansPerPhoto: scansPerPhoto, isSecondScan: findsSimilarPhotos)
            )
            guard !Task.isCancelled else { return }
            cache.badShots = badShotScan.cache
            results.badShots = badShotScan.badShots
        } else {
            results.badShots = []
        }
        updateCategories()
    }

    // MARK: - Progress

    private func showStart(of scan: Scan) {
        // `analysis` is a struct: changing one property is a write to `analysis`,
        // so @Observable sees it and the Home redraws.
        if scan.isFull {
            analysis.newPhotoCount = 0
            analysis.status = .inProgress(analysedCount: 0, totalCount: scan.library.count)
        } else if !scan.newIDs.isEmpty {
            analysis.status = .updating(analysedCount: 0, totalCount: scan.newIDs.count)
        }
    }

    /// The progress callback for one of the slow scans. A full scan counts every photo,
    /// the others only the new ones. A photo checked by one scan out of two is half done.
    private func progressHandler(
        for scan: Scan,
        scansPerPhoto: Int,
        isSecondScan: Bool
    ) -> @MainActor @Sendable (Int, Int) -> Void {
        let totalCount = scan.isFull ? scan.library.count : scan.newIDs.count
        let screenshotCount = results.screenshots.count { scan.isFull || scan.newIDs.contains($0.id) }
        let doneByFirstScan = isSecondScan ? (totalCount - screenshotCount) / scansPerPhoto : 0
        let alreadyDone = screenshotCount + doneByFirstScan
        let isFull = scan.isFull

        return { [weak self] checked, analysed in
            if isFull {
                guard analysed.isMultiple(of: Self.photosPerProgressUpdate) else { return }
                let count = min(alreadyDone + checked / scansPerPhoto, totalCount)
                self?.analysis.status = .inProgress(analysedCount: count, totalCount: totalCount)
            } else if totalCount > 0 {
                let count = min(alreadyDone + analysed / scansPerPhoto, totalCount)
                self?.analysis.status = .updating(analysedCount: count, totalCount: totalCount)
            }
        }
    }

    // MARK: - Results

    /// Publishes the end of a scan and saves its results.
    private func finish(library: [PhotoAsset.ID: Date], settings: AnalysisSettings, changeToken: Data?) {
        if library.isEmpty {
            results = AnalysisResults()
            analysis.status = .emptyLibrary
        } else {
            analysis.status = .completed(totalCount: library.count, lastUpdate: .now)
        }
        updateCategories()
        save(
            SavedResults(
                results: results,
                photoCount: library.count,
                lastUpdate: .now,
                settings: settings,
                changeToken: changeToken
            )
        )
    }

    private func save(_ analysis: SavedResults) {
        lastAnalysis = analysis
        // One save after the other: an old one must not overwrite a newer one.
        saveTask = Task { [previousSave = saveTask] in
            await previousSave?.value
            await analysis.save()
        }
    }

    /// Updates the Home's categories. The ones turned off in Settings are left out:
    /// they disappear at once, before the next scan.
    private func updateCategories() {
        analysis.analysisCategories = results.categories.filter { settings.enabledCategories.contains($0.type) }
    }

    /// What is known about each photo: read from disk the first time.
    private func loadCache() async -> AnalysisCache {
        if let cache { return cache }
        if store == nil {
            store = await AnalysisStore.open()
        }
        let loadedCache = await store?.loadCache() ?? AnalysisCache()
        cache = loadedCache
        return loadedCache
    }

    /// Every photo in the library, with its modification date.
    @concurrent
    private nonisolated static func fetchLibrary() async -> [PhotoAsset.ID: Date] {
        var library: [PhotoAsset.ID: Date] = [:]
        PHAsset.fetchAssets(with: .image, options: nil).enumerateObjects { asset, _, _ in
            library[asset.localIdentifier] = PhotoAsset.modificationDate(of: asset)
        }
        return library
    }
}
