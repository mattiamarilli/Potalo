//
//  SelectablePhotoCellView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// One photo in a results grid. Tapping it selects or deselects it for deletion.
/// Selected photos get a white veil and a blue check; a `badge` (e.g. "Keep")
/// is shown on the top-left when the photo is not selected, a `tag` (e.g. "Blurry")
/// on the bottom-left all the time.
struct SelectablePhotoCellView: View {
    let photo: PhotoAsset
    let isSelected: Bool
    /// Width / height: 3/5 for screenshots, 1 for square cells.
    var aspectRatio: CGFloat = 1
    var badge: String?
    /// Dark label on the bottom-left, always shown: why the photo is here.
    var tag: String?
    /// What VoiceOver calls it: "Screenshot", "Photo"…
    var accessibilityName = "Photo"
    let onToggle: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let cornerRadius: CGFloat = 8
    /// Width of the image asked to PhotoKit, in points.
    private let thumbnailWidth: CGFloat = 120
    private let labelCornerRadius: CGFloat = 6
    private let labelMargin: CGFloat = 6
    /// Kept free on the right of the tag, for the check.
    private let checkmarkRoom: CGFloat = 28

    private var accessibilityText: String {
        guard let date = photo.creationDate else { return accessibilityName }
        return "\(accessibilityName), \(date.formatted(date: .abbreviated, time: .shortened))"
    }

    var body: some View {
        Button(action: onToggle) {
            AssetThumbnailView(
                assetID: photo.id,
                fallbackColor: Color(.systemGray5),
                cornerRadius: cornerRadius,
                targetSize: CGSize(width: thumbnailWidth, height: thumbnailWidth / aspectRatio)
            )
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.white.opacity(0.3))
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .tint)
                        .background(.white, in: .circle)
                        // Grows from nothing; the bouncy spring below makes it overshoot
                        // a little before settling.
                        .transition(.scale)
                        .padding(5)
                        .accessibilityHidden(true)
                }
            }
            .overlay(alignment: .topLeading) {
                if let badge, !isSelected {
                    Text(badge)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(.tint, in: .rect(cornerRadius: labelCornerRadius))
                        .padding(labelMargin)
                }
            }
            .overlay(alignment: .bottomLeading) {
                if let tag {
                    Text(tag)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(.black.opacity(0.62), in: .rect(cornerRadius: labelCornerRadius))
                        .padding(labelMargin)
                        .padding(.trailing, checkmarkRoom)
                }
            }
            .contentShape(.rect)
            // Animates the veil, the check and the badge when the selection changes.
            .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.5), value: isSelected)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(accessibilityText)
        .accessibilityValue(badge.map { isSelected ? "" : $0 } ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack {
        SelectablePhotoCellView(photo: PhotoAsset.samples[0], isSelected: false, badge: "Keep", onToggle: {})
        SelectablePhotoCellView(photo: PhotoAsset.samples[1], isSelected: true, onToggle: {})
        SelectablePhotoCellView(photo: PhotoAsset.samples[2], isSelected: true, aspectRatio: 3 / 5, onToggle: {})
        SelectablePhotoCellView(photo: PhotoAsset.samples[3], isSelected: true, tag: "Blurry", onToggle: {})
    }
    .frame(width: 300)
    .padding()
}
