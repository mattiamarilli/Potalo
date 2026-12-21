//
//  LibraryAnalysis.swift
//  Potalo
//
//  Created by Mattia Marilli on 16/12/2026.
//

import Foundation

struct LibraryAnalysis {
    let status: AnalysisStatus
    let analysisCategories: [AnalysisCategory]
    static let sampleInProgress = LibraryAnalysis(
        status: .inProgress(
            analysedCount: 10,
            totalCount: 100
        ),
        analysisCategories: [
            AnalysisCategory(
                type: .badShots,
                photoCount: 1,
                groupCount: nil,
                dataAmount: 512000000
            ),
            AnalysisCategory(
                type: .duplicates,
                photoCount: 1,
                groupCount: 2,
                dataAmount: 1024
            ),
            AnalysisCategory(
                type: .similarPhotos,
                photoCount: 1,
                groupCount: 2,
                dataAmount: 1024
            ),
            AnalysisCategory(
                type: .screenshots,
                photoCount: 1,
                groupCount: nil,
                dataAmount: 1024
            )
        ]
    )

    var totalBytes: Int64 {
        analysisCategories.reduce(0) {partial, category in  partial + category.dataAmount}
    }
}
