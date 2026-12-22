//
//  SpinnerView.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

/// The app's loader: a grey ring with a blue quarter that goes round once per second.
/// Custom on purpose, instead of the system `ProgressView()`.
struct SpinnerView: View {
    private let size: CGFloat = 22
    private let trackWidth: CGFloat = 1.5
    private let arcWidth: CGFloat = 2
    /// The coloured part of the ring, from 0 to 1.
    private let arcLength = 0.25

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Redraws on every frame; the angle comes from the clock, so there is no state.
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)

            ZStack {
                Circle()
                    .stroke(Color(.systemGray3), lineWidth: trackWidth)
                Circle()
                    .trim(from: 0, to: arcLength)
                    .stroke(.tint, style: StrokeStyle(lineWidth: arcWidth, lineCap: .round))
                    // `trim` starts at 3 o'clock: -90° moves the start to the top.
                    .rotationEffect(.degrees(reduceMotion ? -90 : 360 * turn - 90))
            }
        }
        // A stroke is drawn half outside its circle: leave room for it inside `size`.
        .padding(arcWidth / 2)
        .frame(width: size, height: size)
        // The headline next to it already says what is going on.
        .accessibilityHidden(true)
    }
}

#Preview {
    SpinnerView()
        .padding()
}
