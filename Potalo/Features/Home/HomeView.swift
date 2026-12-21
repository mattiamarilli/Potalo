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

    /// Entrance: the blocks below the title rise one after the other. Here, not in each
    /// block, so blocks that change with the analysis status don't animate in again.
    @State private var hasAppeared = false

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
        .background { AppBackgroundView() }
        // Still set: pushed screens use it for their back button.
        .navigationTitle("Analysis")
        .toolbarVisibility(.hidden, for: .navigationBar)
        .onAppear { hasAppeared = true }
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
            .entrance(.rise, delay: 0.1, isVisible: hasAppeared)
            ProgressCardView(
                headline: "Analyzing your library",
                description: "\(analysedCount.formatted()) of \(totalCount.formatted()) photos · Newest first. Continues while your iPhone is charging.",
                progress: libraryAnalysis.status.progress ?? 0
            )
            .entrance(.rise, delay: 0.18, isVisible: hasAppeared)
            if libraryAnalysis.hasResults {
                categoryList
                    // Results are still changing: categories open once the analysis is complete.
                    .disabled(true)
                    .entrance(.rise, delay: 0.26, isVisible: hasAppeared)
            } else {
                EmptyStateCardView(
                    title: "Nothing Found Yet",
                    description: "Results appear here as they’re found. The first scan takes a while."
                )
                .entrance(.rise, delay: 0.26, isVisible: hasAppeared)
            }

        case .completed(let totalCount, let lastUpdate):
            if libraryAnalysis.hasResults {
                RecoverableSpaceView(
                    bytes: libraryAnalysis.totalBytes,
                    caption: "can be recovered. Nothing is deleted without your confirmation."
                )
                .entrance(.rise, delay: 0.1, isVisible: hasAppeared)
            }
            ProgressCardView(
                headline: "Analysis complete",
                description: "\(totalCount.formatted()) photos analyzed · Updated \(lastUpdate.formatted(.relative(presentation: .named)))",
                progress: 1
            )
            .entrance(.rise, delay: 0.18, isVisible: hasAppeared)
            if libraryAnalysis.hasResults {
                categoryList
                    .entrance(.rise, delay: 0.26, isVisible: hasAppeared)
            } else {
                EmptyStateCardView(
                    title: "Nothing Found",
                    description: "No duplicates, screenshots, similar photos or bad shots. New photos are checked automatically."
                )
                .entrance(.rise, delay: 0.26, isVisible: hasAppeared)
            }

        case .emptyLibrary:
            EmptyLibraryView(onManagePhotoAccessClick: onManagePhotoAccessClick)
                .entrance(.rise, delay: 0.1, isVisible: hasAppeared)
        }
    }

    private var categoryList: some View {
        CategoryListView(
            categories: libraryAnalysis.analysisCategories,
            hasAppeared: hasAppeared,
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
