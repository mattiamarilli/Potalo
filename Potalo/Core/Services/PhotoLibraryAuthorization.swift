//
//  PhotoLibraryAuthorization.swift
//  Potalo
//

import Photos

/// Photo library authorization, behind a protocol so it can be replaced with a mock in tests.
protocol PhotoLibraryAuthorizing {
    var currentStatus: PHAuthorizationStatus { get }
    func requestAccess() async -> PHAuthorizationStatus
}

struct PhotoLibraryAuthorization: PhotoLibraryAuthorizing {
    var currentStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestAccess() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }
}
