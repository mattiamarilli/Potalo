//
//  BadShot.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// A photo that looks badly taken, and why.
/// `nonisolated` + `Sendable`: it is created by the background scan and used by the UI.
nonisolated struct BadShot: Identifiable, Codable, Sendable {
    let photo: PhotoAsset
    /// Never empty, most important first.
    let reasons: [BadShotReason]

    var id: PhotoAsset.ID { photo.id }
    /// The reason shown on the photo's cell.
    var mainReason: BadShotReason { reasons[0] }
}

// MARK: - Sample data (previews only)

extension BadShot {
    /// 18 photos, cycling through every reason.
    static let samples: [BadShot] = PhotoAsset.samples.prefix(18).enumerated().map { index, photo in
        let reasons = BadShotReason.allCases
        return BadShot(photo: photo, reasons: [reasons[index % reasons.count]])
    }
}
