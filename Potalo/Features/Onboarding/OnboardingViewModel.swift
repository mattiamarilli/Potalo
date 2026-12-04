//
//  OnboardingViewModel.swift
//  Potalo
//

import Observation
import Photos

@Observable
final class OnboardingViewModel {
    enum State {
        case idle
        case requesting
        /// The user denied access: the system won't show the prompt again, so they must go through Settings.
        case denied
    }

    private(set) var state: State = .idle
    private let photoLibrary: PhotoLibraryAuthorizing

    init(photoLibrary: PhotoLibraryAuthorizing = PhotoLibraryAuthorization()) {
        self.photoLibrary = photoLibrary
    }

    func refreshStatus() {
        state = Self.isDenied(photoLibrary.currentStatus) ? .denied : .idle
    }

    /// Shows the system prompt. Returns `true` if access was granted (including limited access).
    func requestAccess() async -> Bool {
        state = .requesting
        let status = await photoLibrary.requestAccess()
        switch status {
        case .authorized, .limited:
            state = .idle
            return true
        default:
            state = Self.isDenied(status) ? .denied : .idle
            return false
        }
    }

    private static func isDenied(_ status: PHAuthorizationStatus) -> Bool {
        status == .denied || status == .restricted
    }
}
