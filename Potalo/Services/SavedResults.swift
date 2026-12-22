//
//  SavedResults.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation

/// The results of the last finished analysis, saved as a JSON file: when the app is
/// opened again the Home shows them at once.
nonisolated struct SavedResults: Codable, Sendable {
    var results: AnalysisResults
    var photoCount: Int
    var lastUpdate: Date
    /// The settings that analysis was made with.
    var settings: AnalysisSettings
    /// PhotoKit's bookmark in the history of the library, taken when that analysis
    /// started: tells whether anything changed since.
    var changeToken: Data?

    private static func fileURL() throws -> URL {
        try AnalysisFolder.url().appending(path: "results.json")
    }

    /// `nil` the first time, or if the file can't be read: the analysis is then made again.
    static func load() -> SavedResults? {
        guard let url = try? fileURL(), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SavedResults.self, from: data)
    }

    /// If it fails, the next launch only has more to do: nothing to tell the user.
    @concurrent
    func save() async {
        guard let url = try? Self.fileURL(), let data = try? JSONEncoder().encode(self) else { return }
        // `.atomic`: the old file stays until the new one is complete.
        try? data.write(to: url, options: .atomic)
    }
}
