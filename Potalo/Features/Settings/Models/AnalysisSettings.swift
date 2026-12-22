//
//  AnalysisSettings.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation

/// What the user chose in Settings. Saved in `UserDefaults`, as JSON.
nonisolated struct AnalysisSettings: Codable, Equatable, Sendable {
    /// The categories to look for. The others are skipped and hidden from the Home.
    var enabledCategories = Set(CategoryType.allCases)
    var similarPhotosSensitivity = SimilarPhotosSensitivity.medium
    /// Off: new photos are checked the next time the app is opened.
    var analyzesNewPhotosAutomatically = true

    private static let storageKey = "analysisSettings"

    /// The saved settings, or the default ones the first time.
    static func load() -> AnalysisSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
            let settings = try? JSONDecoder().decode(AnalysisSettings.self, from: data)
        else { return AnalysisSettings() }
        return settings
    }

    /// Whether an analysis with these settings finds the same things as with `other`.
    func findsTheSame(as other: AnalysisSettings) -> Bool {
        enabledCategories == other.enabledCategories && similarPhotosSensitivity == other.similarPhotosSensitivity
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
}
