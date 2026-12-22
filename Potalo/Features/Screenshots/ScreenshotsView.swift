//
//  ScreenshotsView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Grid of all screenshots, by month. Everything starts selected:
/// tap a screenshot to keep it, then Delete removes the selected ones.
struct ScreenshotsView: View {
    let screenshots: [PhotoAsset]
    /// `async`: the screen waits for it, to show the Delete button as busy meanwhile.
    let onDeleteClick: (Set<PhotoAsset.ID>) async -> Void

    /// Screenshots the user tapped to keep. Storing the deselected ones (not the selected)
    /// means "everything selected" needs no setup.
    @State private var deselectedIDs: Set<PhotoAsset.ID> = []
    @State private var isDeleting = false
    /// Entrance: the subtitle and the grid rise one after the other.
    @State private var hasAppeared = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.gridSpacing), count: 4)

    private var selectedScreenshots: [PhotoAsset] {
        screenshots.filter { !deselectedIDs.contains($0.id) }
    }

    private var totalBytes: Int64 {
        screenshots.reduce(0) { $0 + $1.fileSize }
    }

    var body: some View {
        let selected = selectedScreenshots

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("^[\(screenshots.count) photo](inflect: true) · \(totalBytes.formatted(.byteCount(style: .file)))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Metrics.textInset)
                    .padding(.top, 10)
                    .entrance(.rise, delay: Metrics.entranceDelay(at: 0), isVisible: hasAppeared)

                // Lazy: only the cells on screen are created, so thousands of screenshots are fine.
                LazyVGrid(columns: columns, spacing: Metrics.gridSpacing) {
                    ForEach(ScreenshotMonth.grouping(screenshots)) { month in
                        Section {
                            ForEach(month.screenshots) { screenshot in
                                SelectablePhotoCellView(
                                    photo: screenshot,
                                    isSelected: !deselectedIDs.contains(screenshot.id),
                                    aspectRatio: 3 / 5,
                                    accessibilityName: "Screenshot",
                                    onToggle: { toggle(screenshot.id) }
                                )
                            }
                        } header: {
                            PhotoGridSectionHeaderView(
                                title: month.title,
                                detail: "^[\(month.screenshots.count) photo](inflect: true)"
                            )
                        }
                    }
                }
                .entrance(.rise, delay: Metrics.entranceDelay(at: 1), isVisible: hasAppeared)
            }
            .padding(.horizontal, Metrics.screenPadding)
            .padding(.bottom, Metrics.screenPadding)
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if screenshots.isEmpty {
                ContentUnavailableView("No Screenshots", systemImage: "iphone")
                    .allowsHitTesting(false)  // touches go through to the content
            }
        }
        // Back button and title, fixed at the top; swipe from the left edge goes back.
        .screenTitleToolbar("Screenshots")
        .onAppear { hasAppeared = true }
        // The bar floats over the grid; the grid can still scroll above it.
        .safeAreaInset(edge: .bottom) {
            if !screenshots.isEmpty {
                SelectionBarView(
                    selectedCount: selected.count,
                    selectedBytes: selected.reduce(0) { $0 + $1.fileSize },
                    isDeleting: isDeleting,
                    onDeleteClick: { delete(Set(selected.map(\.id))) }
                )
            }
        }
    }

    /// The screenshots the user kept stay deselected, so they can't be deleted by mistake
    /// with a second tap on Delete.
    private func delete(_ ids: Set<PhotoAsset.ID>) {
        Task {
            isDeleting = true
            await onDeleteClick(ids)
            isDeleting = false
        }
    }

    private func toggle(_ id: PhotoAsset.ID) {
        if deselectedIDs.contains(id) {
            deselectedIDs.remove(id)
        } else {
            deselectedIDs.insert(id)
        }
    }
}

#Preview("Screenshots") {
    NavigationStack {
        ScreenshotsView(
            screenshots: PhotoAsset.samples,
            onDeleteClick: { ids in
                print("Delete \(ids.count) screenshots")
                try? await Task.sleep(for: .seconds(1))
            }
        )
    }
}

#Preview("No screenshots") {
    NavigationStack {
        ScreenshotsView(screenshots: [], onDeleteClick: { _ in })
    }
}
