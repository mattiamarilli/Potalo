//
//  EntranceModifier.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The app's entrance animations: a view starts hidden and animates in
/// when `isVisible` turns `true`.
///
/// The screen owns `isVisible` (a `@State` set to `true` in `.onAppear`), not each view:
/// a view that shows up later (e.g. when the analysis completes) finds it already
/// `true` and appears without animating again.
/// With Reduce Motion on, views are always shown, with no animation.
struct EntranceModifier: ViewModifier {
    enum Style {
        /// Rises 18 pt, from blurred and transparent. Titles and content blocks.
        case rise
        /// Grows from 80 %, with a small bounce. Round buttons.
        case popIn
        /// Comes in from 26 pt on the right. List rows.
        case slideIn
        /// Rises 44 pt from the bottom. The floating selection bar.
        case slideUp
        /// Rises 16 pt while fading in, without blur. Onboarding text, Home blocks.
        case fadeUp

        fileprivate var hiddenOffset: CGSize {
            switch self {
            case .rise: CGSize(width: 0, height: 18)
            case .popIn: .zero
            case .slideIn: CGSize(width: 26, height: 0)
            case .slideUp: CGSize(width: 0, height: 44)
            case .fadeUp: CGSize(width: 0, height: 16)
            }
        }

        fileprivate var hiddenScale: CGFloat {
            switch self {
            case .rise: 0.985
            case .popIn: 0.8
            case .slideIn, .slideUp, .fadeUp: 1
            }
        }

        fileprivate var hiddenBlur: CGFloat {
            self == .rise ? 6 : 0
        }

        /// The curves: `cubic-bezier(.2, .8, .2, 1)` is a fast start that
        /// settles slowly; the bouncy one becomes a spring.
        fileprivate var animation: Animation {
            switch self {
            case .rise: .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.75)
            case .popIn: .spring(duration: 0.6, bounce: 0.4)
            case .slideIn: .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.7)
            case .slideUp: .timingCurve(0.2, 0.9, 0.2, 1, duration: 0.8)
            case .fadeUp: .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.6)
            }
        }
    }

    let style: Style
    let delay: Double
    let isVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let isHidden = !isVisible && !reduceMotion

        content
            .opacity(isHidden ? 0 : 1)
            .scaleEffect(isHidden ? style.hiddenScale : 1)
            .offset(isHidden ? style.hiddenOffset : .zero)
            .blur(radius: isHidden ? style.hiddenBlur : 0)
            // Only the change of `isVisible` is animated, not every other change of the view.
            .animation(reduceMotion ? nil : style.animation.delay(delay), value: isVisible)
    }
}

extension View {
    /// Animates the view in when `isVisible` turns `true`, after `delay` seconds.
    /// Different delays on sibling views make them come in one after the other.
    func entrance(_ style: EntranceModifier.Style, delay: Double = 0, isVisible: Bool) -> some View {
        modifier(EntranceModifier(style: style, delay: delay, isVisible: isVisible))
    }
}

/// Tap the screen to play the animations again.
private struct EntrancePreview: View {
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 24) {
            Text("Rise").font(.largeTitle.bold())
                .entrance(.rise, delay: 0.1, isVisible: isVisible)
            Image(systemName: "gearshape.fill").font(.largeTitle)
                .entrance(.popIn, delay: 0.2, isVisible: isVisible)
            Text("Slide in").font(.title)
                .entrance(.slideIn, delay: 0.3, isVisible: isVisible)
            Text("Slide up").font(.title)
                .entrance(.slideUp, delay: 0.4, isVisible: isVisible)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .onAppear { isVisible = true }
        .onTapGesture { isVisible.toggle() }
    }
}

#Preview {
    EntrancePreview()
}
