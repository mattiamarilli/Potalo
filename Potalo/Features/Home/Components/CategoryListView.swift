//
//  CategoryListView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The white card that groups the category rows, with separators between them.
struct CategoryListView: View {
    let categories: [AnalysisCategory]
    /// `false` hides the rows; when it turns `true` they slide in one after the other.
    /// Owned by the screen, so the rows don't slide in again when the list is rebuilt.
    var hasAppeared = true
    let onCategoryClick: (CategoryType) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // `enumerated()` gives the position too, to delay each row a bit more.
            ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                Button {
                    onCategoryClick(category.type)
                } label: {
                    CategoryRowView(analisisCategory: category)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(.rect)
                }
                .buttonStyle(.pressable)
                .entrance(.slideIn, delay: 0.5 + 0.1 * Double(index), isVisible: hasAppeared)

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
    }
}

#Preview("Enabled") {
    CategoryListView(
        categories: LibraryAnalysis.sampleCompleted.analysisCategories,
        onCategoryClick: { print("Clicked \($0.title)") }
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}

#Preview("Disabled (analysis in progress)") {
    CategoryListView(
        categories: LibraryAnalysis.sampleInProgress.analysisCategories,
        onCategoryClick: { print("Clicked \($0.title)") }
    )
    .disabled(true)
    .padding()
    .background(Color(.systemGroupedBackground))
}
