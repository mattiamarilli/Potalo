//
//  EmptyStateCardView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// White card with an icon, a title and a description ("Nothing Found", "No Photos"…).
struct EmptyStateCardView: View {
    let title: String
    let description: String

    var body: some View {
        ContentUnavailableView(
            title,
            systemImage: "photo.on.rectangle",
            description: Text(description)
        )
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: Metrics.cardCornerRadius)
        )
    }
}

#Preview {
    EmptyStateCardView(
        title: "Nothing Found Yet",
        description: "Results appear here as they’re found. The first scan takes a while."
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
