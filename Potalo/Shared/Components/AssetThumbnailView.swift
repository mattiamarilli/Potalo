//
//  AssetThumbnailView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos
import SwiftUI

/// Thumbnail of a photo in the library, loaded with PhotoKit.
/// It fills the frame its parent gives it (set it with `.frame` or `.aspectRatio`).
/// Shows `fallbackColor` while loading, or when there is no photo (e.g. in previews).
struct AssetThumbnailView: View {
    let assetID: String?
    let fallbackColor: Color
    var cornerRadius: CGFloat = 10
    /// Size the image is loaded at, in points: roughly the size it is shown at.
    var targetSize = CGSize(width: 56, height: 56)

    @State private var image: UIImage?
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fallbackColor)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
            // Runs when the view appears, and again if `assetID` changes.
            .task(id: assetID) {
                guard let assetID else { return }
                image = await Self.loadImage(
                    assetID: assetID,
                    targetSize: CGSize(
                        width: targetSize.width * displayScale,
                        height: targetSize.height * displayScale
                    )
                )
            }
            .accessibilityHidden(true)
    }

    /// Turns PhotoKit's callback API into an `async` function.
    /// `nonisolated`: PhotoKit may call the callback off the main thread.
    private nonisolated static func loadImage(assetID: String, targetSize: CGSize) async -> UIImage? {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [assetID], options: nil)
        guard let asset = assets.firstObject else { return nil }

        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat  // one callback, not a blurry one first
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true      // the photo may be only in iCloud

        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
}

#Preview {
    AssetThumbnailView(assetID: nil, fallbackColor: .yellow)
        .frame(width: 56, height: 56)
}
