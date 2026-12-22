//
//  CategoryListView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The white card that groups the category rows, with separators between them.
struct CategoryListView: View {
    let analysis: LibraryAnalysis
    let onCategoryClick: (CategoryType) -> Void

    var body: some View {
        let categories = analysis.categoriesBySize

        VStack(spacing: 0) {
            ForEach(categories) { category in
                Button {
                    onCategoryClick(category.type)
                } label: {
                    CategoryRowView(
                        analisisCategory: category,
                        share: analysis.share(of: category)
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(.rect)
                }
                .buttonStyle(.highlightRow)

                if category.id != categories.last?.id {
                    // 16 padding + 56 thumbnail + 14 spacing: aligned with the text.
                    Divider().padding(.leading, 86)
                }
            }
        }
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 16)
        )
        // The pressed row's highlight follows the card's rounded corners.
        .clipShape(.rect(cornerRadius: 16))
    }
}

#Preview {
    CategoryListView(
        analysis: .sampleCompleted,
        onCategoryClick: { print("Clicked \($0.title)") }
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
