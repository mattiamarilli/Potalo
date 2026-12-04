//
//  OnboardingView.swift
//  Potalo
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Welcome screen shown on first launch. "Continue" requests photo library access.
struct OnboardingView: View {
    var onComplete: () -> Void

    @State private var viewModel = OnboardingViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                features
                    .padding(.top, 48)
            }
            .padding(.horizontal, 32)
            .padding(.top, 40)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            footer
                .padding(.horizontal, 32)
                .padding(.bottom, 4)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .background(.background)
        }
        .background(.background)
        .task { viewModel.refreshStatus() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 12) {
            Text("Welcome to Potalo")
                .font(.largeTitle.bold())
            Text("Choose a set of photos, run an analysis, and decide what to keep.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private var features: some View {
        VStack(spacing: 28) {
            OnboardingFeatureRow(
                symbol: "square.on.square",
                title: "Duplicates & Similar Photos",
                message: "Find repeated shots and keep the best one."
            )
            OnboardingFeatureRow(
                symbol: "minus.circle",
                title: "Bad Shots",
                message: "Blurry, shaky or too dark."
            )
            OnboardingFeatureRow(
                symbol: "iphone",
                title: "Screenshots",
                message: "The ones you no longer need."
            )
        }
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Text("Your photos stay on your iPhone. Analysis happens on device and nothing is uploaded.")
                .padding(.bottom, 16)

            Button(action: primaryAction) {
                Text(viewModel.state == .denied ? "Open Settings" : "Continue")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.primaryButtonLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.accentColor.opacity(0.14), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.state == .requesting)

            Text(viewModel.state == .denied
                 ? "Photo access is turned off. Allow it in Settings to continue."
                 : "You’ll be asked to allow access to your photos.")
                .padding(.top, 12)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }

    // MARK: - Actions

    private func primaryAction() {
        if viewModel.state == .denied {
            openSettings()
            return
        }
        Task {
            if await viewModel.requestAccess() {
                onComplete()
            }
        }
    }

    private func openSettings() {
        #if canImport(UIKit)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
        #elseif os(macOS)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos") {
            openURL(url)
        }
        #endif
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
