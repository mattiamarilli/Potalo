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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Redraws on every frame; the angle comes from the clock, so there is no state.
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)

            ZStack {
                Circle()
                    .stroke(Color(.systemGray3), lineWidth: 1.5)
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(.tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    // `trim` starts at 3 o'clock: -90° moves the start to the top.
                    .rotationEffect(.degrees(reduceMotion ? -90 : 360 * turn - 90))
            }
        }
        .frame(width: 19, height: 19)
        // Room for the stroke, which is drawn half outside the circle: 22 pt in all.
        .padding(1.5)
        // The headline next to it already says what is going on.
        .accessibilityHidden(true)
    }
}

#Preview {
    SpinnerView()
        .padding()
}
