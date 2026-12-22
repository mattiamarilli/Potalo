//
//  LargeTitleHeaderView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Large title of the Home, with an optional round glass Settings button on the same row.
/// It lives inside the page content, so it shares the body's horizontal padding.
/// Pushed screens use `.screenTitleToolbar(_:)` instead, which keeps Back on screen.
struct LargeTitleHeaderView: View {
    let title: String
    var onSettingsClick: (() -> Void)?

    /// Entrance: the title rises, the buttons pop in.
    @State private var hasAppeared = false
    private let entranceDelay = 0.15

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)
                // On one line next to the button, also on small iPhones or with larger text.
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .accessibilityAddTraits(.isHeader)
                .entrance(.rise, delay: entranceDelay, isVisible: hasAppeared)
            Spacer()
            if let onSettingsClick {
                HeaderGlassButton(title: "Settings", systemImage: "slider.horizontal.3", action: onSettingsClick)
                    .entrance(.popIn, delay: entranceDelay, isVisible: hasAppeared)
            }
        }
        .onAppear { hasAppeared = true }
    }
}

#Preview {
    LargeTitleHeaderView(title: "Potalo Analysis", onSettingsClick: { print("Settings") })
        .padding(.horizontal, Metrics.screenPadding)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
}
