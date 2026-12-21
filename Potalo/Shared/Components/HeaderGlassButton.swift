//
//  HeaderGlassButton.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Round glass icon button used in `LargeTitleHeaderView` (Back, Settings).
/// `title` is not shown, but VoiceOver reads it.
struct HeaderGlassButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: systemImage, action: action)
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(.primary)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.large)
    }
}

#Preview {
    HStack {
        HeaderGlassButton(title: "Back", systemImage: "chevron.left", action: {})
        HeaderGlassButton(title: "Settings", systemImage: "slider.horizontal.3", action: {})
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
