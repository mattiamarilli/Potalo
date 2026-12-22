//
//  HomeView.swift
//  Potalo
//
//  Created by Mattia Marilli on 14/12/2026.
//

import SwiftUI

struct HomeView: View {
    let libraryAnalysis: LibraryAnalysis
    var settings = AnalysisSettings()
    let onCategoryClick: (CategoryType) -> Void
    let onManagePhotoAccessClick: () -> Void
    let onSettingsClick: () -> Void

    /// Entrance: the blocks below the title rise one after the other. Here, not in each
    /// block, so blocks that change with the analysis status don't animate in again.
    @State private var hasAppeared = false
    /// Entrance delays, from the top down; the big number comes in at once.
    private let progressDelay = 0.08
    private let resultsDelay = 0.14

    private let title = "Potalo Analysis"
    private let blockSpacing: CGFloat = 20

    var body: some View {
        // The NavigationStack is in RootView, which decides what each category opens.
        ScrollView {
            VStack(alignment: .leading, spacing: blockSpacing) {
                // The header is part of the content (not the navigation bar),
                // so it gets the same horizontal padding as the body.
                LargeTitleHeaderView(title: title, onSettingsClick: onSettingsClick)
                content
            }
            .padding(.horizontal, Metrics.screenPadding)
            .padding(.bottom, Metrics.screenPadding)
        }
        .background(Color(.systemGroupedBackground))
        // Still set: pushed screens use it for their back button.
        .navigationTitle(title)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .onAppear { hasAppeared = true }
    }

    @ViewBuilder
    private var content: some View {
        switch libraryAnalysis.status {
        case .inProgress(let analysedCount, let totalCount):
            recoverableSpace(
                caption: libraryAnalysis.hasResults
                    ? "found so far across your library. Nothing is deleted without your confirmation."
                    : "found so far across your library."
            )
            ProgressCardView(
                headline: "Analyzing your library",
                description:
                    "\(analysedCount.formatted()) of \(totalCount.formatted()) photos · Newest first. Continues while your iPhone is charging.",
                progress: libraryAnalysis.status.progress ?? 0
            )
            .entrance(.fadeUp, delay: progressDelay, isVisible: hasAppeared)
            if libraryAnalysis.hasResults {
                // Open already: their screens update by themselves as the analysis finds more.
                categoryList
                    .entrance(.fadeUp, delay: resultsDelay, isVisible: hasAppeared)
            } else {
                EmptyStateCardView(
                    title: "Nothing Found Yet",
                    description: "Results appear here as they’re found. The first scan takes a while."
                )
                .entrance(.fadeUp, delay: resultsDelay, isVisible: hasAppeared)
            }

        // One branch for both, so the results stay in place when an update starts or ends.
        case .completed, .updating:
            if libraryAnalysis.hasResults {
                recoverableSpace(
                    caption: "can be recovered. Nothing is deleted without your confirmation."
                )
            }
            resultsStatusCard
                .entrance(.fadeUp, delay: progressDelay, isVisible: hasAppeared)
            if libraryAnalysis.hasResults {
                categoryList
                    .entrance(.fadeUp, delay: resultsDelay, isVisible: hasAppeared)
            } else {
                EmptyStateCardView(
                    title: "Nothing Found",
                    description: nothingFoundDescription
                )
                .entrance(.fadeUp, delay: resultsDelay, isVisible: hasAppeared)
            }

        case .emptyLibrary:
            EmptyLibraryView(onManagePhotoAccessClick: onManagePhotoAccessClick)
                .entrance(.fadeUp, isVisible: hasAppeared)
        }
    }

    /// "Analysis complete", or "Checking new photos" while an update runs.
    private var resultsStatusCard: some View {
        ProgressCardView(
            headline: isUpdating ? "Checking new photos" : "Analysis complete",
            description: resultsStatusDescription,
            progress: isUpdating ? updateProgress : 1
        )
        // The card starts afresh, so its bar grows from zero at every update.
        .id(isUpdating)
    }

    private var isUpdating: Bool {
        if case .updating = libraryAnalysis.status { true } else { false }
    }

    /// Never quite 1 while the update runs: the card would show it as complete.
    private var updateProgress: Double {
        min(libraryAnalysis.status.progress ?? 0, 0.99)
    }

    private var resultsStatusDescription: String {
        switch libraryAnalysis.status {
        case .updating(let analysedCount, let totalCount):
            return "\(analysedCount.formatted()) of \(newPhotos(totalCount))"
        case .completed(let totalCount, let lastUpdate):
            let checked =
                libraryAnalysis.newPhotoCount > 0
                ? "\(newPhotos(libraryAnalysis.newPhotoCount)) checked"
                : "\(totalCount.formatted()) photos analyzed"
            return "\(checked) · Updated \(lastUpdate.formatted(.relative(presentation: .named)))"
        case .inProgress, .emptyLibrary:
            return ""
        }
    }

    /// "1 new photo", "40 new photos".
    private func newPhotos(_ count: Int) -> String {
        count == 1 ? "1 new photo" : "\(count.formatted()) new photos"
    }

    /// Names only the categories that were looked for.
    private var nothingFoundDescription: String {
        let names = CategoryType.allCases
            .filter { settings.enabledCategories.contains($0) }
            .map { $0.title.lowercased() }
            .formatted(.list(type: .or))
        let newPhotos = settings.analyzesNewPhotosAutomatically ? " New photos are checked automatically." : ""
        return "No \(names).\(newPhotos)"
    }

    /// The big number, with the breakdown by category once there are results.
    private func recoverableSpace(caption: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            RecoverableSpaceView(bytes: libraryAnalysis.totalBytes, caption: caption)
            if libraryAnalysis.hasResults {
                BreakdownBarView(analysis: libraryAnalysis, hasAppeared: hasAppeared)
                    .padding(.horizontal, Metrics.textInset)
            }
        }
        .entrance(.fadeUp, isVisible: hasAppeared)
    }

    private var categoryList: some View {
        CategoryListView(
            analysis: libraryAnalysis,
            onCategoryClick: onCategoryClick
        )
    }
}

#Preview("Checking new photos") {
    NavigationStack {
        HomeView(
            libraryAnalysis: .sampleUpdating,
            onCategoryClick: { print("Clicked \($0.title)") },
            onManagePhotoAccessClick: {},
            onSettingsClick: {}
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
