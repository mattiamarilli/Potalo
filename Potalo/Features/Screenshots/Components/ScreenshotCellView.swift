//
//  ScreenshotCellView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// One screenshot in the grid. Tapping it selects or deselects it.
struct ScreenshotCellView: View {
    let screenshot: ScreenshotAsset
    let isSelected: Bool
    let onToggle: () -> Void

    private var accessibilityText: String {
        guard let date = screenshot.creationDate else { return "Screenshot" }
        return "Screenshot, \(date.formatted(date: .abbreviated, time: .shortened))"
    }

    var body: some View {
        Button(action: onToggle) {
            AssetThumbnailView(
                assetID: screenshot.id,
                fallbackColor: Color(.systemGray5),
                cornerRadius: 8,
                targetSize: CGSize(width: 90, height: 150)
            )
            .aspectRatio(3 / 5, contentMode: .fit)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.white.opacity(0.3))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .tint)
                        .background(.white, in: .circle)
                        .padding(5)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack {
        ScreenshotCellView(screenshot: ScreenshotAsset.samples[0], isSelected: true, onToggle: {})
        ScreenshotCellView(screenshot: ScreenshotAsset.samples[1], isSelected: false, onToggle: {})
    }
    .frame(width: 200)
    .padding()
}
