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
    
    /// Thumbnail background while the photo loads, or when there is none.
    var color: Color{
        switch self {
        case .duplicates:
            Color.blue
        case .screenshots:
            Color.yellow
        case .similarPhotos:
            Color.red
        case .badShots:
            Color.pink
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
