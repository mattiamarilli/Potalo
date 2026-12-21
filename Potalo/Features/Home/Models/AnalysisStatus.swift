//
//  AnalysisStatus.swift
//  Potalo
//
//  Created by Mattia Marilli on 16/12/2026.
//

import Foundation

enum AnalysisStatus {
    case completed(totalCount: Int, lastUpdate: Date)
    case inProgress(analysedCount: Int, totalCount: Int)
    case emptyLibrary
    
    var progress: Double? {
        switch self {
        case .completed:
            1
        case .inProgress(let analysedCount, let totalCount):
            Double(analysedCount) / Double(totalCount)
        case .emptyLibrary:
            nil
        }
    }
}
