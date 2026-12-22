//
//  DuplicateScanner.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import CryptoKit
import Photos

/// Finds exact duplicates: photos whose original file is identical, byte for byte
/// (imported twice, "Duplicate" in the Photos app…). Photos that only look alike
/// belong to Similar Photos, not here.
///
/// PhotoKit doesn't expose the "Duplicates" album of the Photos app, so Potalo checks
/// the files itself, in two steps:
/// 1. Group photos by file size: identical files must have the same size, and reading
///    the size is quick (no need to open the file).
/// 2. Only for photos sharing a size with another, read the whole file and compute its
///    SHA-256. Equal SHA-256 = identical files.
nonisolated enum DuplicateScanner {

    /// SHA-256 already computed, by photo id: passed back in next time,
    /// so files aren't read again after a library change.
    typealias KnownHashes = [PhotoAsset.ID: Data]

    struct Result: Sendable {
        /// Newest first.
        let groups: [PhotoGroup]
        let hashes: KnownHashes
    }

    /// `onProgress` gets how many photos have been checked so far (every 100 photos).
    /// Screenshots are skipped: they have their own category.
    @concurrent
    static func scan(
        knownHashes: KnownHashes,
        onProgress: (@MainActor @Sendable (Int) -> Void)? = nil
    ) async -> Result {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) == 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        let assets = PHAsset.fetchAssets(with: .image, options: options)

        // 1. Group by file size.
        var assetsBySize: [Int64: [PHAsset]] = [:]
        for index in 0..<assets.count {
            if Task.isCancelled { break }

            let asset = assets.object(at: index)
            let size = PhotoAsset.fileSize(of: asset)
            if size > 0 {
                assetsBySize[size, default: []].append(asset)
            }

            if let onProgress, index.isMultiple(of: 100) {
                await onProgress(index)
            }
        }

        // 2. SHA-256 of the photos that share their size with another.
        var hashes: KnownHashes = [:]
        var assetsByHash: [Data: [PHAsset]] = [:]
        for sameSize in assetsBySize.values where sameSize.count > 1 {
            for asset in sameSize {
                if Task.isCancelled { break }
                let id = asset.localIdentifier
                var hash = knownHashes[id]
                if hash == nil {
                    hash = await sha256(of: asset)
                }
                if let hash {
                    hashes[id] = hash
                    assetsByHash[hash, default: []].append(asset)
                }
            }
        }

        let groups = assetsByHash.values
            .filter { $0.count > 1 }
            .map(makeGroup)
            .sorted { ($0.best.creationDate ?? .distantPast) > ($1.best.creationDate ?? .distantPast) }

        return Result(groups: groups, hashes: hashes)
    }

    /// The files are identical, so the one to keep is the oldest: the original,
    /// rather than the copy made later.
    private static func makeGroup(_ assets: [PHAsset]) -> PhotoGroup {
        let photos =
            assets
            .map(PhotoAsset.init)
            .sorted { ($0.creationDate ?? .distantFuture) < ($1.creationDate ?? .distantFuture) }
        return PhotoGroup(photos: photos)
    }

    /// SHA-256 of the photo's original file, or `nil` if the file isn't on the device
    /// (e.g. only in iCloud): it will be tried again on the next scan.
    private static func sha256(of asset: PHAsset) async -> Data? {
        let resources = PHAssetResource.assetResources(for: asset)
        guard let original = resources.first(where: { $0.type == .photo }) ?? resources.first else {
            return nil
        }

        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = false

        // The file arrives in chunks: each one goes into the hasher, so the whole
        // photo is never in memory at once.
        let hasher = ChunkHasher()
        return await withCheckedContinuation { continuation in
            PHAssetResourceManager.default().requestData(
                for: original,
                options: options,
                dataReceivedHandler: { chunk in
                    hasher.add(chunk)
                },
                completionHandler: { error in
                    continuation.resume(returning: error == nil ? hasher.finish() : nil)
                }
            )
        }
    }

    /// Wraps CryptoKit's `SHA256`, which is a struct to update as data arrives.
    /// A class, so both PhotoKit callbacks can share it. `@unchecked Sendable`: PhotoKit
    /// calls the callbacks one after the other, never at the same time.
    private final class ChunkHasher: @unchecked Sendable {
        private var sha256 = SHA256()

        func add(_ chunk: Data) {
            sha256.update(data: chunk)
        }

        func finish() -> Data {
            Data(sha256.finalize())
        }
    }
}
