//
//  ScreenshotMonth.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Foundation

/// The screenshots taken in one month: a section of the grid.
struct ScreenshotMonth: Identifiable {
    /// First day of the month (`.distantPast` for screenshots without a date).
    let id: Date
    let screenshots: [PhotoAsset]

    var title: String {
        id == .distantPast ? "Unknown Date" : id.formatted(.dateTime.month(.wide).year())
    }

    /// Splits the screenshots by month, newest month first.
    static func grouping(_ screenshots: [PhotoAsset]) -> [ScreenshotMonth] {
        let calendar = Calendar.current
        let byMonth = Dictionary(grouping: screenshots) { screenshot in
            screenshot.creationDate.flatMap { calendar.dateInterval(of: .month, for: $0)?.start }
                ?? .distantPast
        }
        return
            byMonth
            .map { ScreenshotMonth(id: $0.key, screenshots: $0.value) }
            .sorted { $0.id > $1.id }
    }
}
