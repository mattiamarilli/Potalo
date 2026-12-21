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
            HomeView(libraryAnalysis: LibraryAnalysis.sampleInProgress)
        @unknown default:
            PhotoAccessOffView(onOpenSettingsClick: onOpenSettingsClick)
        }
    }

}
