//
//  ProgressCardView.swift
//  Potalo
//
//  Created by Mattia Marilli on 18/12/2026.
//

import SwiftUI

struct ProgressCardView: View {
    let headline: String
    let description: String
    let progress: Double

    private var isComplete: Bool { progress >= 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if isComplete {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .green)
                } else {
                    ProgressView()
                }
                Text(headline).font(.headline)
                Spacer()
                Text(progress.formatted(.percent.precision(.fractionLength(0))))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !isComplete {
                ProgressView(value: progress)
            }
            Text(description)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 16)
        )
    }
}

#Preview("In progress") {
    ProgressCardView(
        headline: "Analyzing your library",
        description: "11,409 of 18,402 photos · Newest first. Continues while your iPhone is charging.",
        progress: 0.62
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}

#Preview("Complete") {
    ProgressCardView(
        headline: "Analysis complete",
        description: "18,402 photos analyzed · Updated just now",
        progress: 1
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
