//
//  PhotoLibraryChanges.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import Photos

/// Tells the app when the photo library changes (photos added, deleted or edited,
/// in Potalo or in any other app), as an `AsyncStream` to read with `for await`.
nonisolated enum PhotoLibraryChanges {

    /// A new stream: registers with PhotoKit now, and unregisters when the stream
    /// ends (that is, when the task reading it is cancelled).
    static func stream() -> AsyncStream<Void> {
        // `bufferingNewest(1)`: if several changes arrive while the app is still busy
        // with the last one, they are kept as a single pending change.
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let observer = Observer(continuation: continuation)
            PHPhotoLibrary.shared().register(observer)
            continuation.onTermination = { _ in
                PHPhotoLibrary.shared().unregisterChangeObserver(observer)
            }
        }
    }

    /// The object PhotoKit calls. PhotoKit wants an `NSObject` with a delegate-style
    /// method; this one just forwards each change into the stream.
    private nonisolated final class Observer: NSObject, PHPhotoLibraryChangeObserver, Sendable {
        private let continuation: AsyncStream<Void>.Continuation

        init(continuation: AsyncStream<Void>.Continuation) {
            self.continuation = continuation
        }

        /// Called by PhotoKit on a background thread.
        func photoLibraryDidChange(_ changeInstance: PHChange) {
            continuation.yield()
        }
    }
}
