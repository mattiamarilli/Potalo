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

    /// What the bar shows: starts at 0 and follows `progress` with an animation,
    /// so on appear the bar grows from the left.
    @State private var shownProgress = 0.0
    /// When the card appeared: the shine on the bar starts a moment after it.
    @State private var appearDate = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isComplete: Bool { progress >= 1 }

    /// `progress` is 0 / 0 (not a number) before the photos are counted.
    private var safeProgress: Double {
        progress.isFinite ? min(max(progress, 0), 1) : 0
    }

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
                Text(safeProgress.formatted(.percent.precision(.fractionLength(0))))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !isComplete {
                ProgressView(value: shownProgress)
                    .overlay {
                        if !reduceMotion {
                            shine
                        }
                    }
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
        .onAppear {
            appearDate = .now
            withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 1.4).delay(0.5)) {
                shownProgress = safeProgress
            }
        }
        .onChange(of: progress) {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
                shownProgress = safeProgress
            }
        }
    }

    /// A band of light that sweeps across the filled part of the bar, every 2.2 seconds.
    /// Drawn from the time (`TimelineView`), so it stays right while the bar grows.
    private var shine: some View {
        TimelineView(.animation) { context in
            GeometryReader { proxy in
                let filledWidth = proxy.size.width * shownProgress
                let bandWidth = filledWidth * 0.4
                let elapsed = context.date.timeIntervalSince(appearDate) - 1.9

                if elapsed > 0 {
                    // 0 → 1 in each 2.2 s round, slow at both ends.
                    let round = elapsed.truncatingRemainder(dividingBy: 2.2) / 2.2
                    let eased = UnitCurve.easeInOut.value(at: round)

                    LinearGradient(
                        colors: [.white.opacity(0), .white.opacity(0.75), .white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: bandWidth)
                    // From just before the fill to just past its end.
                    .offset(x: bandWidth * (-1.2 + 4.4 * eased))
                    .frame(width: filledWidth, height: proxy.size.height, alignment: .leading)
                    .clipped()
                }
            }
        }
        .clipShape(.capsule)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
