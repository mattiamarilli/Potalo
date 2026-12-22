//
//  AnalysisCategory.swift
//  Potalo
//
//  Created by Mattia Marilli on 15/12/2026.
//

import Foundation
import SwiftUI

/// The raw value is saved in the settings: don't rename the cases.
nonisolated enum CategoryType: String, CaseIterable, Codable, Sendable {
    case duplicates
    case similarPhotos
    case screenshots
    case badShots

    var title: String {
        switch self {
        case .duplicates:
            "Duplicates"
        case .screenshots:
            "Screenshots"
        case .similarPhotos:
            "Similar Photos"
        case .badShots:
            "Bad Shots"
        }
    }

    /// Identifies the category in the breakdown bar and in its row.
    var color: Color {
        switch self {
        case .duplicates:
            Color(hex: 0x3D8BD9)
        case .screenshots:
            Color(hex: 0x9B6BD6)
        case .similarPhotos:
            Color(hex: 0x4DA65A)
        case .badShots:
            Color(hex: 0xE5484D)
        }
    }
}

struct AnalysisCategory: Identifiable {
    var id: CategoryType { type }
    let type: CategoryType
    let photoCount: Int
    let groupCount: Int?
    let dataAmount: Int64
    /// Photo shown as the row's thumbnail (`nil` in sample data).
    var previewAssetID: String?
}
