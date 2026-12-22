//
//  PhotoGroupsView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Groups of photos, used by Duplicates and Similar Photos. In each group the best
/// photo is marked "Keep" and the others start selected; tap any photo to change that,
/// then Delete.
struct PhotoGroupsView: View {
    let title: String
    let groups: [PhotoGroup]
    /// Shown when there are no groups.
    let emptyTitle: String
    let emptySystemImage: String
    /// `async`: the screen waits for it, to show the Delete button as busy meanwhile.
    let onDeleteClick: (Set<PhotoAsset.ID>) async -> Void

    /// Photos the user tapped, i.e. whose selection is the opposite of the default
    /// (best photo: not selected; others: selected).
    @State private var toggledIDs: Set<PhotoAsset.ID> = []
    @State private var isDeleting = false
    /// Entrance: the subtitle and the grid rise one after the other.
    @State private var hasAppeared = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.gridSpacing), count: 3)

    private var selectedPhotos: [PhotoAsset] {
        groups.flatMap { group in
            group.photos.filter { isSelected($0, in: group) }
        }
    }

    var body: some View {
        let selected = selectedPhotos
        let photoCount = groups.reduce(0) { $0 + $1.photos.count }

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("^[\(photoCount) photo](inflect: true) · ^[\(groups.count) group](inflect: true) · best shot picked for you")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Metrics.textInset)
                    .padding(.top, 10)
                    .entrance(.rise, delay: Metrics.entranceDelay(at: 0), isVisible: hasAppeared)

                LazyVGrid(columns: columns, spacing: Metrics.gridSpacing) {
                    // `enumerated()` gives the position too, for the "Group 1, 2…" titles.
                    ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
                        Section {
                            ForEach(group.photos) { photo in
                                SelectablePhotoCellView(
                                    photo: photo,
                                    isSelected: isSelected(photo, in: group),
                                    badge: photo.id == group.best.id ? "Keep" : nil,
                                    onToggle: { toggle(photo.id) }
                                )
                            }
                        } header: {
                            PhotoGridSectionHeaderView(
                                title: "Group \(index + 1)",
                                detail: detail(for: group)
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
            if groups.isEmpty {
                ContentUnavailableView(emptyTitle, systemImage: emptySystemImage)
                    .allowsHitTesting(false)  // touches go through to the content
            }
        }
        // Back button and title, fixed at the top; swipe from the left edge goes back.
        .screenTitleToolbar(title)
        .onAppear { hasAppeared = true }
        .safeAreaInset(edge: .bottom) {
            if !groups.isEmpty {
                SelectionBarView(
                    selectedCount: selected.count,
                    selectedBytes: selected.reduce(0) { $0 + $1.fileSize },
                    isDeleting: isDeleting,
                    onDeleteClick: { delete(Set(selected.map(\.id))) }
                )
            }
        }
    }

    private func isSelected(_ photo: PhotoAsset, in group: PhotoGroup) -> Bool {
        let selectedByDefault = photo.id != group.best.id
        // `!=` between two Bools is an "exclusive or": a tap flips the default.
        return selectedByDefault != toggledIDs.contains(photo.id)
    }

    private func detail(for group: PhotoGroup) -> LocalizedStringKey {
        if let date = group.best.creationDate {
            "^[\(group.photos.count) photo](inflect: true) · \(date.formatted(.dateTime.month(.abbreviated).day()))"
        } else {
            "^[\(group.photos.count) photo](inflect: true)"
        }
    }

    private func delete(_ ids: Set<PhotoAsset.ID>) {
        Task {
            isDeleting = true
            await onDeleteClick(ids)
            // Deleted photos are gone; forget the taps on them.
            toggledIDs.subtract(ids)
            isDeleting = false
        }
    }

    private func toggle(_ id: PhotoAsset.ID) {
        if toggledIDs.contains(id) {
            toggledIDs.remove(id)
        } else {
            toggledIDs.insert(id)
        }
    }
}

#Preview("Groups") {
    NavigationStack {
        PhotoGroupsView(
            title: "Similar Photos",
            groups: PhotoGroup.samples,
            emptyTitle: "No Similar Photos",
            emptySystemImage: "square.stack",
            onDeleteClick: { ids in
                print("Delete \(ids.count) photos")
                try? await Task.sleep(for: .seconds(1))
            }
        )
    }
}

#Preview("No groups") {
    NavigationStack {
        PhotoGroupsView(
            title: "Duplicates",
            groups: [],
            emptyTitle: "No Duplicates",
            emptySystemImage: "square.on.square",
            onDeleteClick: { _ in }
        )
    }
}
