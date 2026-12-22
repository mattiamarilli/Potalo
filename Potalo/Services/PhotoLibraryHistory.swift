//
//  PhotoLibraryHistory.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import Photos

/// Asks PhotoKit whether the library changed since a given moment, also while the app
/// was closed.
nonisolated enum PhotoLibraryHistory {

    /// The current moment in the library's history, to save and pass to `hasChanged`.
    static func currentToken() -> Data? {
        let token = PHPhotoLibrary.shared().currentChangeToken
        return try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
    }

    /// Whether any photo was added, edited or deleted. When PhotoKit can't tell (token
    /// too old, access to some photos only) the answer is yes: checking again is safe.
    @concurrent
    static func hasChanged(since tokenData: Data?) async -> Bool {
        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized,
            let tokenData,
            let token = try? NSKeyedUnarchiver.unarchivedObject(ofClass: PHPersistentChangeToken.self, from: tokenData),
            let changes = try? PHPhotoLibrary.shared().fetchPersistentChanges(since: token)
        else { return true }

        return changes.contains { change in
            guard let details = try? change.changeDetails(for: .asset) else { return true }
            return !details.insertedLocalIdentifiers.isEmpty
                || !details.updatedLocalIdentifiers.isEmpty
                || !details.deletedLocalIdentifiers.isEmpty
        }
    }
}
