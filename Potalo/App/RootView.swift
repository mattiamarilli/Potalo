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
    @State private var navigationPath: [CategoryType] = []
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
            // `path` is the stack of open screens: appending a category pushes its screen.
            NavigationStack(path: $navigationPath) {
                HomeView(
                    libraryAnalysis: analyzer.analysis,
                    onCategoryClick: { navigationPath.append($0) },
                    onManagePhotoAccessClick: onOpenSettingsClick,
                    onSettingsClick: {}  // TODO: open the Settings screen
                )
                .navigationDestination(for: CategoryType.self) { category in
                    categoryScreen(for: category)
                }
            }
            // Starts the analysis when access is granted. On the stack, not on HomeView,
            // so it doesn't run again every time you come back from a category.
            .task { await analyzer.analyze() }
        @unknown default:
            PhotoAccessOffView(onOpenSettingsClick: onOpenSettingsClick)
        }
    }

    @ViewBuilder
    private func categoryScreen(for category: CategoryType) -> some View {
        switch category {
        case .screenshots:
            ScreenshotsView(
                screenshots: analyzer.screenshots,
                onDeleteClick: { _ in }  // TODO: delete the selected screenshots (milestone 6)
            )
        case .duplicates, .similarPhotos, .badShots:
            // Hidden from the Home until they are implemented.
            ContentUnavailableView(category.title, systemImage: "hammer")
        }
    }
}
