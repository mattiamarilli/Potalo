//
//  CategoryRowView.swift
//  Potalo
//
//  Created by Mattia Marilli on 17/12/2026.
//

import SwiftUI

struct CategoryRowView: View {
    let analisisCategory: AnalysisCategory
    // false inside a `.disabled(true)` container: the row can't be opened.
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 14) {
            AssetThumbnailView(
                assetID: analisisCategory.previewAssetID,
                fallbackColor: analisisCategory.type.color
            )
            .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 0) {
                Text(analisisCategory.type.title).font(.headline)

                HStack(spacing: 4) {

                    Text(
                        "^[\(analisisCategory.photoCount) photo](inflect: true)"
                    ).font(.subheadline).foregroundStyle(
                        .secondary
                    )
                    if let groupCount = analisisCategory.groupCount {
                        Text("·").foregroundStyle(
                            .secondary
                        ).font(.subheadline)
                        Text("^[\(groupCount) group](inflect: true)").font(
                            .subheadline
                        ).foregroundStyle(
                            .secondary
                        )
                    }
                }
                Text(
                    "\(analisisCategory.dataAmount.formatted(.byteCount(style: .file))) to recover"
                )
                .font(.subheadline).foregroundStyle(
                    .tint
                )
            }
            Spacer()
            if isEnabled {
                Image(systemName: "chevron.right").foregroundStyle(
                    .tertiary
                ).fontWeight(.bold)
            }
        }

    }
}

#Preview {
    CategoryRowView(
        analisisCategory: AnalysisCategory(
            type: CategoryType.similarPhotos,
            photoCount: 20,
            groupCount: 2,
            dataAmount: 612000
        )
    )
}
