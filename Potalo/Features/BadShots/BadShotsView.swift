//
//  BadShotsView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Grid of the bad shots, each with its reason on it ("Blurry", "Dark"…).
/// The segments on top show only one kind. Everything starts selected:
/// tap a photo to keep it, then Delete removes the selected ones that are shown.
struct BadShotsView: View {
    let badShots: [BadShot]
    /// `async`: the screen waits for it, to show the Delete button as busy meanwhile.
    let onDeleteClick: (Set<PhotoAsset.ID>) async -> Void

    @State private var filter = BadShotFilter.all
    /// Photos the user tapped to keep. Storing the deselected ones (not the selected)
    /// means "everything selected" needs no setup. Kept when the filter changes.
    @State private var deselectedIDs: Set<PhotoAsset.ID> = []
    @State private var isDeleting = false
    /// Entrance: the subtitle, the segments and the grid rise one after the other.
    @State private var hasAppeared = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.gridSpacing), count: 3)

    private var shownBadShots: [BadShot] {
        badShots.filter(filter.includes)
    }

    /// "1,204 photos · 2.4 GB · blurry, shaky, dark": the kinds found, in order.
    private var summary: String {
        let bytes = badShots.reduce(0) { $0 + $1.photo.fileSize }
        let kinds = Set(badShots.flatMap(\.reasons)).sorted().map { $0.tag.lowercased() }
        let photos = badShots.count == 1 ? "1 photo" : "\(badShots.count.formatted()) photos"
        return ([photos, bytes.formatted(.byteCount(style: .file))] + [kinds.joined(separator: ", ")])
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var body: some View {
        let shown = shownBadShots
        let selected = shown.filter { !deselectedIDs.contains($0.id) }.map(\.photo)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Metrics.textInset)
                    .padding(.top, 10)
                    .entrance(.rise, delay: Metrics.entranceDelay(at: 0), isVisible: hasAppeared)

                Picker("Show", selection: $filter) {
                    ForEach(BadShotFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.top, 12)
                .entrance(.rise, delay: Metrics.entranceDelay(at: 1), isVisible: hasAppeared)

                // Lazy: only the cells on screen are created, so thousands of photos are fine.
                LazyVGrid(columns: columns, spacing: Metrics.gridSpacing) {
                    ForEach(shown) { badShot in
                        SelectablePhotoCellView(
                            photo: badShot.photo,
                            isSelected: !deselectedIDs.contains(badShot.id),
                            tag: badShot.mainReason.tag,
                            accessibilityName: "\(badShot.mainReason.tag) photo",
                            onToggle: { toggle(badShot.id) }
                        )
                    }
                }
                .padding(.top, 16)
                .entrance(.rise, delay: Metrics.entranceDelay(at: 2), isVisible: hasAppeared)
            }
            .padding(.horizontal, Metrics.screenPadding)
            .padding(.bottom, Metrics.screenPadding)
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if badShots.isEmpty {
                ContentUnavailableView("No Bad Shots", systemImage: "camera.metering.unknown")
                    .allowsHitTesting(false)  // touches go through to the content
            } else if shown.isEmpty {
                ContentUnavailableView("Nothing Here", systemImage: "line.3.horizontal.decrease")
                    .allowsHitTesting(false)
            }
        }
        // Back button and title, fixed at the top; swipe from the left edge goes back.
        .screenTitleToolbar("Bad Shots")
        .onAppear { hasAppeared = true }
        // The bar floats over the grid; the grid can still scroll above it.
        .safeAreaInset(edge: .bottom) {
            if !badShots.isEmpty {
                SelectionBarView(
                    selectedCount: selected.count,
                    selectedBytes: selected.reduce(0) { $0 + $1.fileSize },
                    isDeleting: isDeleting,
                    onDeleteClick: { delete(Set(selected.map(\.id))) }
                )
            }
        }
    }

    /// The photos the user kept stay deselected, so they can't be deleted by mistake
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

#Preview("Bad shots") {
    NavigationStack {
        BadShotsView(
            badShots: BadShot.samples,
            onDeleteClick: { ids in
                print("Delete \(ids.count) photos")
                try? await Task.sleep(for: .seconds(1))
            }
        )
    }
}

#Preview("No bad shots") {
    NavigationStack {
        BadShotsView(badShots: [], onDeleteClick: { _ in })
    }
}
