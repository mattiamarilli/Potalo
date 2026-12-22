//
//  SimilarPhotosSensitivity.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

/// How alike two photos must be to end up in the same Similar Photos group.
nonisolated enum SimilarPhotosSensitivity: String, CaseIterable, Codable, Sendable {
    case low
    case medium
    case high

    var title: String {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }

    /// Vision feature prints closer than this are the same scene. `medium` was found by
    /// trying; lower = stricter (fewer, tighter groups), higher = looser.
    var maxDistance: Double {
        switch self {
        case .low: 0.3
        case .medium: 0.4
        case .high: 0.5
        }
    }
}
