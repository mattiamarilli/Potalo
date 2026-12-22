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

    // The bar grows on appear; when it's done, the shine starts.
    private let growDelay = 0.5
    private let growDuration = 1.4
    /// Seconds between one sweep of the shine and the next.
    private let shinePeriod = 2.2
    /// Width of the shine, as a share of the filled part.
    private let shineWidth = 0.4
    /// Where the shine starts and ends, in multiples of its own width:
    /// from just before the filled part to just past its end.
    private let shineStart = -1.2
    private let shineEnd = 3.2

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
                        .accessibilityHidden(true)
                } else {
                    SpinnerView()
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
        .padding(.horizontal, Metrics.cardPadding)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: Metrics.cardCornerRadius)
        )
        .onAppear {
            appearDate = .now
            withAnimation(reduceMotion ? nil : .smoothOut(duration: growDuration).delay(growDelay)) {
                shownProgress = safeProgress
            }
        }
        .onChange(of: progress) {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
                shownProgress = safeProgress
            }
        }
    }

    /// A band of light that sweeps across the filled part of the bar, again and again.
    /// Drawn from the time (`TimelineView`), so it stays right while the bar grows.
    private var shine: some View {
        TimelineView(.animation) { context in
            GeometryReader { proxy in
                let filledWidth = proxy.size.width * shownProgress
                let bandWidth = filledWidth * shineWidth
                let elapsed = context.date.timeIntervalSince(appearDate) - (growDelay + growDuration)

                if elapsed > 0 {
                    // 0 → 1 in each round, slow at both ends.
                    let round = elapsed.truncatingRemainder(dividingBy: shinePeriod) / shinePeriod
                    let eased = UnitCurve.easeInOut.value(at: round)

                    LinearGradient(
                        colors: [.white.opacity(0), .white.opacity(0.75), .white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: bandWidth)
                    .offset(x: bandWidth * (shineStart + (shineEnd - shineStart) * eased))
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
