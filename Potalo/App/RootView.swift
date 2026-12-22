//
//  RootView.swift
//  Potalo
//
//  Created by Mattia Marilli on 14/12/2026.
//

import Photos
import SwiftUI

struct RootView: View {
    @Environment(\.openURL) private var openURL
    @State private var analyzer = LibraryAnalyzer()
    @State private var navigationPath: [Route] = []
    @State private var deleteErrorMessage: String?
    @State private var photoPermission = PHPhotoLibrary.authorizationStatus(
        for: .readWrite
    )

    private func onContinueClick() {
        Task {
            photoPermission = await PHPhotoLibrary.requestAuthorization(
                for: .readWrite
            )
        }
    }

    private func onOpenSettingsClick() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }

    var body: some View {
        switch photoPermission {
        case .notDetermined:
            WelcomeView(onContinueClick: onContinueClick)
        case .restricted, .denied:
            PhotoAccessOffView(onOpenSettingsClick: onOpenSettingsClick)
        case .authorized, .limited:
            // `path` is the stack of open screens: appending a route pushes its screen.
            NavigationStack(path: $navigationPath) {
                HomeView(
                    libraryAnalysis: analyzer.analysis,
                    settings: analyzer.settings,
                    onCategoryClick: { navigationPath.append(.category($0)) },
                    onManagePhotoAccessClick: onOpenSettingsClick,
                    onSettingsClick: { navigationPath.append(.settings) }
                )
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .category(let category):
                        categoryScreen(for: category)
                    case .settings:
                        SettingsView(
                            settings: $analyzer.settings,
                            photoAccess: photoPermission == .limited ? "Limited access" : "Full access"
                        )
                    }
                }
            }
            // Starts the analysis when access is granted. On the stack, not on HomeView,
            // so it doesn't run again every time you come back from a category.
            .task { await analyzer.analyze() }
            // Runs while the stack is on screen; SwiftUI cancels it when it goes away,
            // which stops the observation.
            .task { await analyzer.observeLibraryChanges() }
            .onChange(of: analyzer.settings) { oldSettings, newSettings in
                newSettings.save()
                Task { await analyzer.settingsDidChange(from: oldSettings) }
            }
            // Shown when `deleteErrorMessage` is set; dismissing it sets it back to nil.
            .alert(
                "Couldn’t Delete Photos",
                isPresented: Binding(
                    get: { deleteErrorMessage != nil },
                    set: { if !$0 { deleteErrorMessage = nil } }
                ),
                actions: { Button("OK") {} },
                message: { Text(deleteErrorMessage ?? "") }
            )
        @unknown default:
            PhotoAccessOffView(onOpenSettingsClick: onOpenSettingsClick)
        }
    }

    /// Deletes photos from a category screen; goes back to the Home if that
    /// category has nothing left.
    private func deletePhotos(_ ids: Set<PhotoAsset.ID>, from category: CategoryType) async {
        do {
            try await analyzer.deletePhotos(ids)
            let isCategoryEmpty =
                switch category {
                case .screenshots: analyzer.screenshots.isEmpty
                case .duplicates: analyzer.duplicateGroups.isEmpty
                case .similarPhotos: analyzer.similarGroups.isEmpty
                case .badShots: analyzer.badShots.isEmpty
                }
            if isCategoryEmpty {
                navigationPath.removeAll()
            }
        } catch {
            deleteErrorMessage = error.localizedDescription
        }
    }

    @ViewBuilder
    private func categoryScreen(for category: CategoryType) -> some View {
        switch category {
        case .duplicates:
            PhotoGroupsView(
                title: category.title,
                groups: analyzer.duplicateGroups,
                emptyTitle: "No Duplicates",
                emptySystemImage: "square.on.square",
                onDeleteClick: { await deletePhotos($0, from: .duplicates) }
            )
        case .screenshots:
            ScreenshotsView(
                screenshots: analyzer.screenshots,
                onDeleteClick: { await deletePhotos($0, from: .screenshots) }
            )
        case .similarPhotos:
            PhotoGroupsView(
                title: category.title,
                groups: analyzer.similarGroups,
                emptyTitle: "No Similar Photos",
                emptySystemImage: "square.stack",
                onDeleteClick: { await deletePhotos($0, from: .similarPhotos) }
            )
        case .badShots:
            BadShotsView(
                badShots: analyzer.badShots,
                onDeleteClick: { await deletePhotos($0, from: .badShots) }
            )
        }
    }
}
