//
//  PhotoDeleter.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos

/// Deletes photos from the library with PhotoKit.
/// iOS always asks the user to confirm with its own alert; deleted photos
/// go to "Recently Deleted", where they stay for 30 days.
nonisolated enum PhotoDeleter {

    enum DeleteResult {
        case deleted
        /// The user tapped "Don't Allow" in the system alert.
        case cancelled
    }

    /// `throws`: anything other than a cancel (e.g. a photo that no longer exists)
    /// is passed up to the caller as an error.
    @concurrent
    static func delete(assetIDs: Set<String>) async throws -> DeleteResult {
        do {
            // The block runs on PhotoKit's own queue: everything it needs is fetched inside.
            try await PHPhotoLibrary.shared().performChanges {
                let assets = PHAsset.fetchAssets(withLocalIdentifiers: Array(assetIDs), options: nil)
                PHAssetChangeRequest.deleteAssets(assets)
            }
            return .deleted
        } catch let error as PHPhotosError where error.code == .userCancelled {
            return .cancelled
        }
    }
}
