//
//  AnalysisFolder.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Foundation

/// Where the analysis is saved on disk: Application Support/Analysis.
nonisolated enum AnalysisFolder {
    /// Creates the folder if needed. Left out of backups: photo ids are only valid on
    /// this device, and everything here can be worked out again from the photos.
    static func url() throws -> URL {
        var folder = URL.applicationSupportDirectory.appending(path: "Analysis", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        return folder
    }
}
