//
//  PhotoAsset+PhotoKit.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos

/// Builds a `PhotoAsset` from PhotoKit's `PHAsset`. Kept here, in Services,
/// so the model itself doesn't depend on PhotoKit.
nonisolated extension PhotoAsset {
    /// Reads the file size from disk: call it off the main thread.
    init(_ asset: PHAsset) {
        self.init(
            id: asset.localIdentifier,
            creationDate: asset.creationDate,
            fileSize: Self.fileSize(of: asset)
        )
    }

    /// When the photo was last modified; `distantPast` if PhotoKit doesn't know.
    static func modificationDate(of asset: PHAsset) -> Date {
        asset.modificationDate ?? .distantPast
    }

    /// Size on disk of the asset's original photo.
    /// "fileSize" is not a documented key, but it is the common way to read it.
    static func fileSize(of asset: PHAsset) -> Int64 {
        let resources = PHAssetResource.assetResources(for: asset)
        let original = resources.first { $0.type == .photo } ?? resources.first
        return original?.value(forKey: "fileSize") as? Int64 ?? 0
    }
}
