//
//  SimilarPhotoScanner.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos
import UIKit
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

    /// Feature prints closer than this are the same scene. Found by trying:
    /// lower = stricter (fewer, tighter groups), higher = looser.
    private static let maxDistance = 0.4
    /// Photos further apart in time than this are never in the same group.
    private static let maxTimeGap: TimeInterval = 60

    private struct Candidate {
        let asset: PHAsset
        let date: Date
        let isLandscape: Bool
        let featurePrint: FeaturePrintObservation
    }

    /// `excludedIDs`: photos to leave out (the copies already in Duplicates, so the same
    /// space isn't counted twice). Screenshots are skipped: they have their own category.
    /// `onProgress` gets how many photos have been checked so far.
    @concurrent
    static func scan(
        excluding excludedIDs: Set<PhotoAsset.ID>,
        cache oldCache: Cache,
        onProgress: (@MainActor @Sendable (Int) -> Void)? = nil
    ) async -> Result {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) == 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        // Oldest first: photos taken one after the other end up next to each other.
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let assets = PHAsset.fetchAssets(with: .image, options: options)

        var cache = Cache()
        var candidates: [Candidate] = []

        // 1. A feature print for every photo.
        for index in 0..<assets.count {
            if Task.isCancelled { break }
            if let onProgress, index.isMultiple(of: 20) {
                await onProgress(index)
            }

            let asset = assets.object(at: index)
            let id = asset.localIdentifier
            guard !excludedIDs.contains(id), let date = asset.creationDate else { continue }

            var featurePrint = oldCache.featurePrints[id]
            if featurePrint == nil {
                featurePrint = await makeFeaturePrint(of: asset)
            }
            if let featurePrint {
                cache.featurePrints[id] = featurePrint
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

        // 2. Walk the photos in time order and group the ones that look alike.
        var groupsOfAssets: [[PHAsset]] = []
        var current: [Candidate] = []
        for candidate in candidates {
            if belongs(candidate, to: current) {
                current.append(candidate)
            } else {
                if current.count > 1 { groupsOfAssets.append(current.map(\.asset)) }
                current = [candidate]
            }
        }
        if current.count > 1 { groupsOfAssets.append(current.map(\.asset)) }

        // 3. In each group, the best shot first: Vision's aesthetics score
        // (sharpness, exposure, composition…). Only for grouped photos: it's slow.
        var groups: [PhotoGroup] = []
        for assetsInGroup in groupsOfAssets {
            if Task.isCancelled { break }
            var scored: [(asset: PHAsset, score: Float)] = []
            for asset in assetsInGroup {
                let id = asset.localIdentifier
                var score = oldCache.scores[id]
                if score == nil {
                    score = await aestheticsScore(of: asset)
                }
                cache.scores[id] = score
                scored.append((asset, score ?? -1))
            }
            let photos = scored
                .sorted { $0.score > $1.score }
                .map { PhotoAsset($0.asset) }
            groups.append(PhotoGroup(photos: photos))
        }

        groups.sort { ($0.best.creationDate ?? .distantPast) > ($1.best.creationDate ?? .distantPast) }
        return Result(groups: groups, cache: cache)
    }

    /// A photo joins the current group only if it was taken shortly after the last one,
    /// has the same orientation, and looks like **every** photo already in the group.
    /// (Checking only one of them let in photos that resembled one member but not the others.)
    private static func belongs(_ candidate: Candidate, to group: [Candidate]) -> Bool {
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
            // tune `maxDistance` on real photos.
            print("Similar? \(distance <= maxDistance ? "yes" : "no ") distance \(distance.formatted(.number.precision(.fractionLength(2))))  \(member.asset.localIdentifier) ↔ \(candidate.asset.localIdentifier)")
            #endif
            return distance <= maxDistance
        }
    }

    // MARK: - Vision

    private static func makeFeaturePrint(of asset: PHAsset) async -> FeaturePrintObservation? {
        guard let (image, orientation) = image(of: asset) else { return nil }
        return try? await GenerateImageFeaturePrintRequest().perform(on: image, orientation: orientation)
    }

    private static func aestheticsScore(of asset: PHAsset) async -> Float? {
        guard let (image, orientation) = image(of: asset) else { return nil }
        let observation = try? await CalculateImageAestheticsScoresRequest()
            .perform(on: image, orientation: orientation)
        return observation?.overallScore
    }

    /// A small version of the photo (Vision shrinks it anyway), or `nil` if it isn't
    /// on the device (e.g. only in iCloud): it will be tried again on the next scan.
    private static func image(of asset: PHAsset) -> (CGImage, CGImagePropertyOrientation)? {
        let options = PHImageRequestOptions()
        options.isSynchronous = true          // we are already off the main thread
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = false

        var image: UIImage?
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 384, height: 384),
            contentMode: .aspectFit,
            options: options
        ) { result, _ in
            image = result
        }

        guard let image, let cgImage = image.cgImage else { return nil }
        return (cgImage, orientation(of: image))
    }

    /// `UIImage` and Vision name the same orientations differently.
    private static func orientation(of image: UIImage) -> CGImagePropertyOrientation {
        switch image.imageOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }
}
