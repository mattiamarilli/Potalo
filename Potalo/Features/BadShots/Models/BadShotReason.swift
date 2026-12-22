//
//  BadShotReason.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// Why a photo looks like a bad shot. Each one comes from a different check
/// (see `BadShotScanner`). The cases are in order of importance: the first one
/// a photo has is the one shown on its cell. They are saved by number: if the order
/// changes, change `AnalysisStore.version` and the saved results too.
nonisolated enum BadShotReason: Int, CaseIterable, Codable, Comparable, Sendable {
    /// Out of focus: few sharp details (Laplacian).
    case blurry
    /// Moved while shooting: details smeared in one direction (edge analysis).
    case shaky
    /// Mostly black (Core Image histogram).
    case tooDark
    /// Mostly white, details burnt out (Core Image histogram).
    case overexposed
    /// Vision's aesthetics score is very low.
    case unappealing
    /// Vision says it's a "utility" picture: a receipt, a document, a whiteboard…
    case uninteresting

    /// Label shown on the photo.
    var tag: String {
        switch self {
        case .blurry: "Blurry"
        case .shaky: "Shaky"
        case .tooDark: "Dark"
        case .overexposed: "Too Bright"
        case .unappealing: "Unappealing"
        case .uninteresting: "Uninteresting"
        }
    }

    static func < (lhs: BadShotReason, rhs: BadShotReason) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
