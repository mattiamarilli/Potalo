//
//  EmptyLibraryView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Home content when the library has no photos at all.
struct EmptyLibraryView: View {
    let onManagePhotoAccessClick: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            EmptyStateCardView(
                title: "No Photos",
                description: "Your photo library is empty. Photos you add are analyzed automatically."
            )
            VStack(spacing: 4) {
                Text("Expecting to see photos here? Check that Potalo can access them.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Manage Photo Access", action: onManagePhotoAccessClick)
                    .fontWeight(.semibold)
                    .controlSize(.large)
            }
            .padding(.horizontal, 16)
        }
    }
}

#Preview {
    EmptyLibraryView(onManagePhotoAccessClick: { print("Manage Photo Access") })
        .padding()
        .background(Color(.systemGroupedBackground))
}
