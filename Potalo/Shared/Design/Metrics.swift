//
//  Metrics.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

/// Sizes and timings shared by several screens. A value used by one view only
/// stays in that view.
enum Metrics {
    /// Left and right margin of a screen's content.
    static let screenPadding: CGFloat = 20
    /// Extra inset of loose text (captions, headers), to line up with the cards' round corners.
    static let textInset: CGFloat = 4

    static let cardCornerRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16

    /// Gap between the photos in a grid, both ways.
    static let gridSpacing: CGFloat = 6

    /// Entrance delay of the block at `index` in a photo screen: each comes in
    /// a moment after the one above it.
    static func entranceDelay(at index: Int) -> Double {
        0.1 + 0.08 * Double(index)
    }
}
