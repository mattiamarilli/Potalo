//
//  RecoverableSpaceView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The big "4.2 GB" headline at the top of the Home, with a caption below.
struct RecoverableSpaceView: View {
    let bytes: Int64
    let caption: String

    private var formattedBytes: String {
        // With 0 bytes the default style says "Zero KB": we want "0 MB".
        if bytes == 0 {
            bytes.formatted(
                .byteCount(style: .file, allowedUnits: .mb, spellsOutZero: false)
            )
        } else {
            bytes.formatted(.byteCount(style: .file))
        }
    }

    /// Blue → violet → cyan → blue, twice, so the colours can slide without a seam.
    private static let flowColors: [Color] = {
        let violet = Color(red: 125 / 255, green: 92 / 255, blue: 1)       // #7D5CFF
        let cyan = Color(red: 0, green: 179 / 255, blue: 230 / 255)        // #00B3E6
        return [.accentColor, violet, cyan, .accentColor, violet, cyan, .accentColor]
    }()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Redraws on every frame, so the gradient can move; paused when nothing moves.
            TimelineView(.animation(paused: reduceMotion || bytes == 0)) { context in
                Text(formattedBytes)
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(numberStyle(at: context.date))
            }
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// With something to recover, a gradient that flows to the left, one loop every
    /// 5 seconds; otherwise plain grey.
    private func numberStyle(at date: Date) -> AnyShapeStyle {
        guard bytes > 0 else { return AnyShapeStyle(Color(.tertiaryLabel)) }

        // 0 → 1 every 5 seconds.
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) / 5
        // The gradient is 4 times as wide as the text (x = 0…1) and moves left by half
        // its width: at the end it looks exactly as at the start, so the loop has no jump.
        let start = -2 * phase
        return AnyShapeStyle(
            LinearGradient(
                colors: Self.flowColors,
                startPoint: UnitPoint(x: start, y: 0.5),
                endPoint: UnitPoint(x: start + 4, y: 0.5)
            )
        )
    }
}

#Preview("With results") {
    RecoverableSpaceView(
        bytes: 4_232_000_000,
        caption: "found so far across your library. Nothing is deleted without your confirmation."
    )
    .padding()
}

#Preview("Nothing found") {
    RecoverableSpaceView(
        bytes: 0,
        caption: "found so far across your library."
    )
    .padding()
}
