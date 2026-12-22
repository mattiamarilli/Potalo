//
//  AnalysisImageLoader.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos
import UIKit

/// Loads a small version of a photo for the analyses (Vision, Core Image…),
/// which don't need the full resolution. Used by the scanners, off the main thread.
nonisolated enum AnalysisImageLoader {

    /// The photo, at most `maxSide` pixels on its longer side, with its orientation;
    /// `nil` if it isn't on the device (e.g. only in iCloud): the scan tries again next time.
    static func image(of asset: PHAsset, maxSide: CGFloat) -> (CGImage, CGImagePropertyOrientation)? {
        let options = PHImageRequestOptions()
        options.isSynchronous = true          // the scanners are already off the main thread
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = false

        var image: UIImage?
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: maxSide, height: maxSide),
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
