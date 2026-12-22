//
//  LibraryAnalysis.swift
//  Potalo
//
//  Created by Mattia Marilli on 16/12/2026.
//

import Foundation

struct LibraryAnalysis {
    var status: AnalysisStatus
    var analysisCategories: [AnalysisCategory]
    /// How many new photos the last update checked; 0 after a full analysis.
    var newPhotoCount = 0

    var totalBytes: Int64 {
        analysisCategories.reduce(0) { partial, category in
            partial + category.dataAmount
        }
    }

    /// The order shown in the Home: the category that frees the most space first.
    var categoriesBySize: [AnalysisCategory] {
        analysisCategories.sorted { $0.dataAmount > $1.dataAmount }
    }

    /// How much of the recoverable space is in this category, from 0 to 1.
    func share(of category: AnalysisCategory) -> Double {
        totalBytes > 0 ? Double(category.dataAmount) / Double(totalBytes) : 0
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

    /// Results in place, checking the photos added since
    static let sampleUpdating = LibraryAnalysis(
        status: .updating(analysedCount: 12, totalCount: 40),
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
