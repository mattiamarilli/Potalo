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

    var totalBytes: Int64 {
        analysisCategories.reduce(0) { partial, category in
            partial + category.dataAmount
        }
    }

    var hasResults: Bool {
        !analysisCategories.isEmpty
    }
}

// MARK: - Sample data (used by the previews and, for now, by the app)

extension LibraryAnalysis {
    private static let sampleCategories = [
        AnalysisCategory(
            type: .duplicates,
            photoCount: 86,
            groupCount: 38,
            dataAmount: 612_000_000
        ),
        AnalysisCategory(
            type: .screenshots,
            photoCount: 1_204,
            groupCount: nil,
            dataAmount: 2_100_000_000
        ),
        AnalysisCategory(
            type: .similarPhotos,
            photoCount: 214,
            groupCount: 61,
            dataAmount: 1_100_000_000
        ),
        AnalysisCategory(
            type: .badShots,
            photoCount: 212,
            groupCount: nil,
            dataAmount: 420_000_000
        ),
    ]

    /// 2a · Analyzing, with results
    static let sampleInProgress = LibraryAnalysis(
        status: .inProgress(analysedCount: 11_409, totalCount: 18_402),
        analysisCategories: sampleCategories
    )

    /// 2b · Analyzing, nothing found yet
    static let sampleInProgressNothingFound = LibraryAnalysis(
        status: .inProgress(analysedCount: 812, totalCount: 18_402),
        analysisCategories: []
    )

    /// 2c · Complete, with results
    static let sampleCompleted = LibraryAnalysis(
        status: .completed(totalCount: 18_402, lastUpdate: .now),
        analysisCategories: sampleCategories
    )

    /// 2d · Complete, nothing found
    static let sampleCompletedNothingFound = LibraryAnalysis(
        status: .completed(totalCount: 18_402, lastUpdate: .now),
        analysisCategories: []
    )

    /// 2e · Empty library
    static let sampleEmptyLibrary = LibraryAnalysis(
        status: .emptyLibrary,
        analysisCategories: []
    )
}
