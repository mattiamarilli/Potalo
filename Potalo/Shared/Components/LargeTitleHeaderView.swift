//
//  LargeTitleHeaderView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Large title with optional round glass buttons on the same row:
/// Back on the left, Settings on the right.
/// It lives inside the page content, so it shares the body's horizontal padding.
struct LargeTitleHeaderView: View {
    let title: String
    var onBackClick: (() -> Void)? = nil
    var onSettingsClick: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let onBackClick {
                HeaderGlassButton(title: "Back", systemImage: "chevron.left", action: onBackClick)
            }
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let onSettingsClick {
                HeaderGlassButton(title: "Settings", systemImage: "slider.horizontal.3", action: onSettingsClick)
            }
        }
    }
}

#Preview("Settings") {
    LargeTitleHeaderView(title: "Analysis", onSettingsClick: { print("Settings") })
        .padding(.horizontal, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
}

#Preview("Back") {
    LargeTitleHeaderView(title: "Screenshots", onBackClick: { print("Back") })
        .padding(.horizontal, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
}
