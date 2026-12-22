//
//  AnalysisCategory.swift
//  Potalo
//
//  Created by Mattia Marilli on 15/12/2026.
//

import Foundation
import SwiftUI

enum CategoryType{
    case duplicates
    case screenshots
    case similarPhotos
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
            Color(red: 61 / 255, green: 139 / 255, blue: 217 / 255)    // #3D8BD9
        case .screenshots:
            Color(red: 155 / 255, green: 107 / 255, blue: 214 / 255)   // #9B6BD6
        case .similarPhotos:
            Color(red: 77 / 255, green: 166 / 255, blue: 90 / 255)     // #4DA65A
        case .badShots:
            Color(red: 229 / 255, green: 72 / 255, blue: 77 / 255)     // #E5484D
        }
    }
}

struct AnalysisCategory: Identifiable {
    var id: CategoryType {type}
    let type: CategoryType
    let photoCount: Int
    let groupCount: Int?
    let dataAmount: Int64
    /// Photo shown as the row's thumbnail (`nil` in sample data).
    var previewAssetID: String? = nil
}
