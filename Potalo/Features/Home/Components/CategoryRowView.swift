//
//  CategoryRowView.swift
//  Potalo
//
//  Created by Mattia Marilli on 17/12/2026.
//

import SwiftUI

struct CategoryRowView: View {
    private static let thumbnailSize: CGFloat = 56
    private static let spacing: CGFloat = 14
    /// Where the text starts, from the row's left edge. The list aligns its separators to it.
    static let textLeading = thumbnailSize + spacing

    private let dotSize: CGFloat = 8

    let analisisCategory: AnalysisCategory
    /// Share of the total recoverable space, from 0 to 1.
    let share: Double
    // false inside a `.disabled(true)` container: the row can't be opened.
    @Environment(\.isEnabled) private var isEnabled

    private var formattedShare: String {
        // Rounding would show "0%" for a small category.
        if share > 0 && share < 0.01 {
            "<1%"
        } else {
            share.formatted(.percent.precision(.fractionLength(0)))
        }
    }

    /// "214 photos · 61 groups", as a single text so it's laid out as a whole.
    private var countText: Text {
        if let groupCount = analisisCategory.groupCount {
            Text("^[\(analisisCategory.photoCount) photo](inflect: true) · ^[\(groupCount) group](inflect: true)")
        } else {
            Text("^[\(analisisCategory.photoCount) photo](inflect: true)")
        }
    }

    var body: some View {
        HStack(spacing: Self.spacing) {
            AssetThumbnailView(
                assetID: analisisCategory.previewAssetID,
                fallbackColor: analisisCategory.type.color.opacity(0.5)
            )
            .frame(width: Self.thumbnailSize, height: Self.thumbnailSize)
            VStack(alignment: .leading, spacing: 0) {
                Text(analisisCategory.type.title).font(.headline)

                countText
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    // Always one line: with big numbers it shrinks a little instead of wrapping.
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 6) {
                    // Same colour as the category's segment in the breakdown bar.
                    Circle()
                        .fill(analisisCategory.type.color)
                        .frame(width: dotSize, height: dotSize)
                    Text(
                        "\(analisisCategory.dataAmount.formatted(.byteCount(style: .file))) to recover"
                    )
                    .font(.subheadline).foregroundStyle(
                        .tint
                    )
                }
            }
            // Takes all the free width. A Spacer would add its own spacing and minimum width.
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(formattedShare)
                .fixedSize()
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(
                    Color(.tertiarySystemGroupedBackground),
                    in: .rect(cornerRadius: 10)
                )
            if isEnabled {
                Image(systemName: "chevron.right")
                    .fontWeight(.bold)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }

    }
}

#Preview("Groups, two-digit share") {
    CategoryRowView(
        analisisCategory: AnalysisCategory(
            type: .similarPhotos,
            photoCount: 12_214,
            groupCount: 3_061,
            dataAmount: 1_100_000_000
        ),
        share: 0.26
    )
    .padding(.horizontal, 36)
}
