//
//  ScreenshotScanner.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos

/// Finds the screenshots in the photo library with PhotoKit.
/// `nonisolated`: it isn't tied to the main actor like the rest of the app.
nonisolated enum ScreenshotScanner {

    /// All screenshots, newest first.
    /// `@concurrent` runs this off the main thread: reading the size of
    /// thousands of files would otherwise freeze the UI.
    @concurrent
    static func scan() async -> [PhotoAsset] {
        let options = PHFetchOptions()
        // iOS already tags screenshots: filter on that bit of `mediaSubtypes`.
        options.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) != 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        let result = PHAsset.fetchAssets(with: .image, options: options)

        var screenshots: [PhotoAsset] = []
        screenshots.reserveCapacity(result.count)
        for index in 0..<result.count {
            screenshots.append(PhotoAsset(result.object(at: index)))
        }
        return screenshots
    }
}
