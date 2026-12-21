//
//  PhotoStackIllustrationView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The illustration at the top of the onboarding screens: three similar photos
/// fanned out, the best one in front.
/// - `.welcome`: loops every 6 seconds. The side photos slide behind the best one
///   and fade, the best one grows a little, and a blue check pops on it; then back.
/// - `.locked`: still and grey, with a lock on the front photo.
struct PhotoStackIllustrationView: View {
    enum Style {
        case welcome
        case locked
    }

    let style: Style

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// What changes during the loop, all together.
    struct Pose {
        /// 0: side photos fanned out; 1: hidden behind the best one.
        var merge = 0.0
        var bestScale = 1.0
        /// 0: check hidden; 1: shown. Goes a bit past 1 for the bounce.
        var check = 0.0
    }

    var body: some View {
        Group {
            switch style {
            case .welcome:
                if reduceMotion {
                    // Still: photos fanned out, check shown.
                    stack(Pose(check: 1))
                } else {
                    KeyframeAnimator(initialValue: Pose(), repeating: true) { pose in
                        stack(pose)
                    } keyframes: { _ in
                        Self.loop
                    }
                }
            case .locked:
                stack(Pose())
            }
        }
        // Just enough for the fanned-out photos, the grown best one and its badge,
        // so the title can sit right below.
        .frame(maxWidth: .infinity)
        .frame(height: 190)
        .accessibilityElement()
        .accessibilityLabel(
            style == .welcome
                ? "Similar photos stack up and the best one is kept"
                : "Photos are locked until access is allowed in Settings"
        )
        .accessibilityAddTraits(.isImage)
    }

    private func stack(_ pose: Pose) -> some View {
        let isLocked = style == .locked
        let spread = 1 - pose.merge

        return ZStack {
            IllustrationPhotoCardView(isGrayscale: isLocked, shadowOpacity: isLocked ? 0.12 : 0.16)
                .opacity(isLocked ? 0.7 : spread)
                .rotationEffect(.degrees(-10 * spread))
                .offset(x: -62 * spread)

            IllustrationPhotoCardView(
                sceneShift: 15,
                isBlurred: !isLocked,
                isGrayscale: isLocked,
                shadowOpacity: isLocked ? 0.12 : 0.16
            )
            .opacity(isLocked ? 0.7 : spread)
            .rotationEffect(.degrees(10 * spread))
            .offset(x: 62 * spread)

            IllustrationPhotoCardView(sceneShift: 7, isGrayscale: isLocked)
                .overlay(alignment: .topTrailing) {
                    if isLocked {
                        badge(systemImage: "lock", size: 38, color: Color(.systemGray))
                            .offset(x: 12, y: -12)
                    } else {
                        badge(systemImage: "checkmark", size: 30, color: .accentColor)
                            .scaleEffect(0.3 + 0.7 * pose.check)
                            .opacity(min(max(pose.check, 0), 1))
                            .offset(x: 9, y: -9)
                    }
                }
                .scaleEffect(pose.bestScale)
        }
    }

    private func badge(systemImage: String, size: CGFloat, color: Color) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.5, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: .circle)
            .padding(3)
            .background(.white, in: .circle)
    }

    // MARK: - The 6-second loop

    /// The curves: smooth for the photos, with overshoot for the check.
    private static let smooth = UnitCurve.bezier(
        startControlPoint: UnitPoint(x: 0.45, y: 0),
        endControlPoint: UnitPoint(x: 0.25, y: 1)
    )
    private static let bouncy = UnitCurve.bezier(
        startControlPoint: UnitPoint(x: 0.3, y: 1.4),
        endControlPoint: UnitPoint(x: 0.5, y: 1)
    )

    /// One track per property; each adds up to 6 seconds. A `LinearKeyframe` to the
    /// same value is a pause.
    @KeyframesBuilder<Pose>
    private static var loop: some Keyframes<Pose> {
        KeyframeTrack(\.merge) {
            LinearKeyframe(0, duration: 1.32)                         // 0 – 22 %
            LinearKeyframe(1, duration: 1.08, timingCurve: smooth)    // → 40 %
            LinearKeyframe(1, duration: 2.52)                         // → 82 %
            LinearKeyframe(0, duration: 0.84, timingCurve: smooth)    // → 96 %
            LinearKeyframe(0, duration: 0.24)                         // → 100 %
        }
        KeyframeTrack(\.bestScale) {
            LinearKeyframe(1, duration: 1.8)                          // 0 – 30 %
            LinearKeyframe(1.1, duration: 0.96, timingCurve: smooth)  // → 46 %
            LinearKeyframe(1.1, duration: 2.16)                       // → 82 %
            LinearKeyframe(1, duration: 0.84, timingCurve: smooth)    // → 96 %
            LinearKeyframe(1, duration: 0.24)                         // → 100 %
        }
        KeyframeTrack(\.check) {
            LinearKeyframe(0, duration: 2.4)                          // 0 – 40 %
            LinearKeyframe(1, duration: 0.6, timingCurve: bouncy)     // → 50 %
            LinearKeyframe(1, duration: 1.92)                         // → 82 %
            LinearKeyframe(0, duration: 0.48, timingCurve: bouncy)    // → 90 %
            LinearKeyframe(0, duration: 0.6)                          // → 100 %
        }
    }
}

#Preview("Welcome") {
    PhotoStackIllustrationView(style: .welcome)
}

#Preview("Locked") {
    PhotoStackIllustrationView(style: .locked)
}
