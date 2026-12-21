//
//  HomeView.swift
//  Potalo
//
//  Created by Mattia Marilli on 14/12/2026.
//

import SwiftUI

struct HomeView: View {
    let libraryAnalysis: LibraryAnalysis
    let onCategoryClick: (CategoryType) -> Void
    let onManagePhotoAccessClick: () -> Void
    let onSettingsClick: () -> Void

    var body: some View {
        // The NavigationStack is in RootView, which decides what each category opens.
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // The header is part of the content (not the navigation bar),
                // so it gets the same 20 pt horizontal padding as the body.
                LargeTitleHeaderView(title: "Analysis", onSettingsClick: onSettingsClick)
                content
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color(.systemGroupedBackground))
        // Still set: pushed screens use it for their back button.
        .navigationTitle("Analysis")
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private var content: some View {
        switch libraryAnalysis.status {
        case .inProgress(let analysedCount, let totalCount):
            RecoverableSpaceView(
                bytes: libraryAnalysis.totalBytes,
                caption: libraryAnalysis.hasResults
                    ? "found so far across your library. Nothing is deleted without your confirmation."
                    : "found so far across your library."
            )
            ProgressCardView(
                headline: "Analyzing your library",
                description: "\(analysedCount.formatted()) of \(totalCount.formatted()) photos · Newest first. Continues while your iPhone is charging.",
                progress: libraryAnalysis.status.progress ?? 0
            )
            if libraryAnalysis.hasResults {
                categoryList
                    // Results are still changing: categories open once the analysis is complete.
                    .disabled(true)
            } else {
                EmptyStateCardView(
                    title: "Nothing Found Yet",
                    description: "Results appear here as they’re found. The first scan takes a while."
                )
            }

        case .completed(let totalCount, let lastUpdate):
            if libraryAnalysis.hasResults {
                RecoverableSpaceView(
                    bytes: libraryAnalysis.totalBytes,
                    caption: "can be recovered. Nothing is deleted without your confirmation."
                )
            }
            ProgressCardView(
                headline: "Analysis complete",
                description: "\(totalCount.formatted()) photos analyzed · Updated \(lastUpdate.formatted(.relative(presentation: .named)))",
                progress: 1
            )
            if libraryAnalysis.hasResults {
                categoryList
            } else {
                EmptyStateCardView(
                    title: "Nothing Found",
                    description: "No duplicates, screenshots, similar photos or bad shots. New photos are checked automatically."
                )
            }

        case .emptyLibrary:
            EmptyLibraryView(onManagePhotoAccessClick: onManagePhotoAccessClick)
        }
    }

    private var categoryList: some View {
        CategoryListView(
            categories: libraryAnalysis.analysisCategories,
            onCategoryClick: onCategoryClick
        )
    }
}

#Preview("2a · Analyzing · results") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleInProgress,
            onCategoryClick: { print("Clicked \($0.title)") },
            onManagePhotoAccessClick: {},
            onSettingsClick: {}
        )
    }
}

#Preview("2b · Analyzing · nothing found yet") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleInProgressNothingFound,
            onCategoryClick: { _ in },
            onManagePhotoAccessClick: {},
            onSettingsClick: {}
        )
    }
}

#Preview("2c · Complete · results") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleCompleted,
            onCategoryClick: { print("Clicked \($0.title)") },
            onManagePhotoAccessClick: {},
            onSettingsClick: {}
        )
    }
}

#Preview("2d · Complete · nothing found") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleCompletedNothingFound,
            onCategoryClick: { _ in },
            onManagePhotoAccessClick: {},
            onSettingsClick: {}
        )
    }
}

#Preview("2e · Empty library") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleEmptyLibrary,
            onCategoryClick: { _ in },
            onManagePhotoAccessClick: { print("Manage Photo Access") },
            onSettingsClick: {}
        )
    }
}
