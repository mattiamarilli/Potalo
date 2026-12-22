//
//  BadShotFilter.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// The segments above the Bad Shots grid. There are six reasons but only room for
/// a few segments, so the reasons are grouped.
enum BadShotFilter: CaseIterable, Identifiable {
    case all
    case blurry
    case shaky
    /// Too dark or too bright.
    case lighting
    /// Unappealing or uninteresting.
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .blurry: "Blurry"
        case .shaky: "Shaky"
        case .lighting: "Lighting"
        case .other: "Other"
        }
    }

    /// Whether a photo shows up under this segment. A photo with several reasons
    /// shows up under each of them.
    func includes(_ badShot: BadShot) -> Bool {
        switch self {
        case .all: true
        case .blurry: badShot.reasons.contains(.blurry)
        case .shaky: badShot.reasons.contains(.shaky)
        case .lighting: badShot.reasons.contains { $0 == .tooDark || $0 == .overexposed }
        case .other: badShot.reasons.contains { $0 == .unappealing || $0 == .uninteresting }
        }
    }
}
