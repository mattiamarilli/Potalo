//
//  BreakdownBarView.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

/// The coloured bar under the big number: one segment per category,
/// as wide as its share of the recoverable space.
struct BreakdownBarView: View {
    let analysis: LibraryAnalysis
    /// The segments grow from the left when this turns `true`.
    var hasAppeared = true

    private let height: CGFloat = 10
    private let spacing: CGFloat = 3
    /// Keeps a tiny category visible.
    private let minSegmentWidth: CGFloat = 4

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let categories = analysis.categoriesBySize

        // GeometryReader gives the available width, to split it between the segments.
        GeometryReader { geometry in
            let count = CGFloat(categories.count)
            let gaps = spacing * max(count - 1, 0)
            // Every segment gets the minimum, the rest is split by share.
            let widthToSplit = max(geometry.size.width - gaps - minSegmentWidth * count, 0)

            HStack(spacing: spacing) {
                ForEach(categories) { category in
                    category.type.color
                        .frame(width: minSegmentWidth + widthToSplit * analysis.share(of: category))
                        .scaleEffect(x: hasAppeared || reduceMotion ? 1 : 0, anchor: .leading)
                }
            }
            .animation(
                reduceMotion ? nil : .smoothOut(duration: 1).delay(0.3),
                value: hasAppeared
            )
        }
        .frame(height: height)
        .clipShape(.capsule)
        // VoiceOver reads the bar as one element.
        .accessibilityElement()
        .accessibilityLabel("Breakdown")
        .accessibilityValue(
            categories
                .map { "\($0.type.title) \(analysis.share(of: $0).formatted(.percent.precision(.fractionLength(0))))" }
                .formatted(.list(type: .and))
        )
    }
}

#Preview {
    BreakdownBarView(analysis: .sampleInProgress)
        .padding()
}
