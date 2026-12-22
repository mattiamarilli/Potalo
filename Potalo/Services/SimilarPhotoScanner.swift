//
//  SimilarPhotoScanner.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos
import Vision

/// Finds similar photos: shots of the same scene taken one after the other
/// (bursts, a few tries of the same picture…). Not identical files: those are Duplicates.
///
/// For each photo, Vision computes a "feature print": a list of numbers that describes
/// what the image shows. Two feature prints can be compared: the smaller the distance,
/// the more alike the photos look.
nonisolated enum SimilarPhotoScanner {

    /// Results computed so far, by photo id: passed back in next time, so after a
    /// library change only new photos go through Vision again.
    struct Cache: Sendable {
        var featurePrints: [PhotoAsset.ID: FeaturePrintObservation] = [:]
        /// Vision's aesthetics score (-1…1), only for photos that ended up in a group.
        var scores: [PhotoAsset.ID: Float] = [:]
    }

    struct Result: Sendable {
        /// Newest first.
        let groups: [PhotoGroup]
        let cache: Cache
    }

    /// Photos further apart in time than this are never in the same group.
    private static let maxTimeGap: TimeInterval = 60
    /// Longest side, in pixels, of the image given to Vision: small is enough, and faster.
    private static let analysisImageSide: CGFloat = 384

    private struct Candidate {
        let asset: PHAsset
        let date: Date
        let isLandscape: Bool
        let featurePrint: FeaturePrintObservation
    }

    /// `excludedIDs`: photos to leave out (the copies already in Duplicates, so the same
    /// space isn't counted twice). Screenshots are skipped: they have their own category.
    /// `maxDistance`: feature prints closer than this are the same scene.
    /// New Vision results are saved in `store` as they are computed.
    /// `onProgress` gets how many photos have been checked so far, and how many of them
    /// had to go through Vision.
    @concurrent
    static func scan(
        excluding excludedIDs: Set<PhotoAsset.ID>,
        maxDistance: Double,
        cache oldCache: Cache,
        store: AnalysisStore?,
        onProgress: @MainActor @Sendable (_ checked: Int, _ analysed: Int) -> Void
    ) async -> Result {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) == 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        // Oldest first: photos taken one after the other end up next to each other.
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let assets = PHAsset.fetchAssets(with: .image, options: options)

        var cache = oldCache
        // 1. A feature print for every photo.
        let candidates = await findCandidates(
            in: assets,
            excluding: excludedIDs,
            cache: &cache,
            store: store,
            onProgress: onProgress
        )

        // 2. Photos that look alike, together. 3. In each group, the best shot first.
        var groups: [PhotoGroup] = []
        for assetsInGroup in groupLookalikes(candidates, maxDistance: maxDistance) {
            if Task.isCancelled { break }
            groups.append(await rankGroup(assetsInGroup, cache: &cache, store: store))
        }

        groups.sort { ($0.best.creationDate ?? .distantPast) > ($1.best.creationDate ?? .distantPast) }
        return Result(groups: groups, cache: cache)
    }

    // MARK: - Steps

    /// The photos to compare, with their feature print: from `cache` when it's there,
    /// otherwise made now. `cache` is `inout`: the function writes in the caller's variable.
    private static func findCandidates(
        in assets: PHFetchResult<PHAsset>,
        excluding excludedIDs: Set<PhotoAsset.ID>,
        cache: inout Cache,
        store: AnalysisStore?,
        onProgress: @MainActor @Sendable (_ checked: Int, _ analysed: Int) -> Void
    ) async -> [Candidate] {
        var candidates: [Candidate] = []
        var analysedCount = 0
        for index in 0..<assets.count {
            if Task.isCancelled { break }
            let asset = assets.object(at: index)
            let id = asset.localIdentifier
            guard !excludedIDs.contains(id), let date = asset.creationDate else { continue }

            if cache.featurePrints[id] == nil, let featurePrint = await makeFeaturePrint(of: asset) {
                cache.featurePrints[id] = featurePrint
                await store?.save(featurePrint: featurePrint, for: asset)
                analysedCount += 1
                await onProgress(index + 1, analysedCount)
            }
            if let featurePrint = cache.featurePrints[id] {
                candidates.append(
                    Candidate(
                        asset: asset,
                        date: date,
                        isLandscape: asset.pixelWidth > asset.pixelHeight,
                        featurePrint: featurePrint
                    )
                )
            }
        }
        return candidates
    }

    /// Walks the photos in time order and groups the ones that look alike.
    private static func groupLookalikes(_ candidates: [Candidate], maxDistance: Double) -> [[PHAsset]] {
        var groups: [[PHAsset]] = []
        var current: [Candidate] = []
        for candidate in candidates {
            if belongs(candidate, to: current, maxDistance: maxDistance) {
                current.append(candidate)
            } else {
                if current.count > 1 { groups.append(current.map(\.asset)) }
                current = [candidate]
            }
        }
        if current.count > 1 { groups.append(current.map(\.asset)) }
        return groups
    }

    /// Puts the best shot first, by Vision's aesthetics score (sharpness, exposure,
    /// composition…). Only for grouped photos: it's slow.
    private static func rankGroup(
        _ assets: [PHAsset],
        cache: inout Cache,
        store: AnalysisStore?
    ) async -> PhotoGroup {
        var scored: [(asset: PHAsset, score: Float)] = []
        for asset in assets {
            let id = asset.localIdentifier
            if cache.scores[id] == nil, let score = await aestheticsScore(of: asset) {
                cache.scores[id] = score
                await store?.save(aestheticsScore: score, for: asset)
            }
            scored.append((asset, cache.scores[id] ?? -1))
        }
        let photos =
            scored
            .sorted { $0.score > $1.score }
            .map { PhotoAsset($0.asset) }
        return PhotoGroup(photos: photos)
    }

    /// A photo joins the current group only if it was taken shortly after the last one,
    /// has the same orientation, and looks like **every** photo already in the group.
    /// (Checking only one of them let in photos that resembled one member but not the others.)
    private static func belongs(_ candidate: Candidate, to group: [Candidate], maxDistance: Double) -> Bool {
        guard let last = group.last,
            candidate.date.timeIntervalSince(last.date) <= maxTimeGap,
            candidate.isLandscape == last.isLandscape
        else { return false }

        // `allSatisfy` stops at the first photo that is too different.
        return group.allSatisfy { member in
            guard let distance = try? candidate.featurePrint.distance(to: member.featurePrint) else {
                return false
            }
            #if DEBUG
            // In Xcode's console: the distances of the photos that were compared, to
            // tune `SimilarPhotosSensitivity` on real photos.
            print(
                "Similar? \(distance <= maxDistance ? "yes" : "no ") distance \(distance.formatted(.number.precision(.fractionLength(2))))  \(member.asset.localIdentifier) ↔ \(candidate.asset.localIdentifier)"
            )
            #endif
            return distance <= maxDistance
        }
    }

    // MARK: - Vision

    private static func makeFeaturePrint(of asset: PHAsset) async -> FeaturePrintObservation? {
        guard let (image, orientation) = AnalysisImageLoader.image(of: asset, maxSide: analysisImageSide) else { return nil }
        return try? await GenerateImageFeaturePrintRequest().perform(on: image, orientation: orientation)
    }

    private static func aestheticsScore(of asset: PHAsset) async -> Float? {
        guard let (image, orientation) = AnalysisImageLoader.image(of: asset, maxSide: analysisImageSide) else { return nil }
        let observation = try? await CalculateImageAestheticsScoresRequest()
            .perform(on: image, orientation: orientation)
        return observation?.overallScore
    }
}
