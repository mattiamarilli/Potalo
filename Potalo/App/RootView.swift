//
//  RootView.swift
//  Potalo
//

import SwiftUI

/// Decides what to show at launch: onboarding on first run, then Home.
struct RootView: View {
    @AppStorage(StorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false

    var body: some View {
        ZStack {
            if hasCompletedOnboarding {
                HomeView()
                    .transition(.opacity)
            } else {
                OnboardingView {
                    withAnimation { hasCompletedOnboarding = true }
                }
                .transition(.opacity)
            }
        }
    }
}

enum StorageKeys {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}

#Preview {
    RootView()
}
