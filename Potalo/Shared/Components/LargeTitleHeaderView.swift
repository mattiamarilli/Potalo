//
//  LargeTitleHeaderView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Large title with a round glass Settings button on the same row.
/// It lives inside the page content, so it shares the body's horizontal padding.
struct LargeTitleHeaderView: View {
    let title: String
    let onSettingsClick: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Settings", systemImage: "slider.horizontal.3", action: onSettingsClick)
                .labelStyle(.iconOnly)
                .font(.title3)
                .foregroundStyle(.primary)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
        }
    }
}

#Preview {
    LargeTitleHeaderView(title: "Analysis", onSettingsClick: { print("Settings") })
        .padding(.horizontal, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
}
