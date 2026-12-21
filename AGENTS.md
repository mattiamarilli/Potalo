# AGENTS.md

## Context

Potalo is a SwiftUI iOS app that finds duplicates, screenshots, similar photos and bad shots in the photo library, entirely on device. Overview and structure are in [README.md](README.md).

## Stack and conventions

- Swift 6, SwiftUI, deployment target iOS 27.2. No third-party dependencies.
- Apple frameworks: Photos (PhotoKit); later Vision and SwiftData.
- One type per file, file named after the type. For now all code lives in `Potalo/App/`.
- Every View has at least one `#Preview`, with sample data where needed (e.g. `LibraryAnalysis.sampleInProgress`).
- Views receive data and callbacks as properties (`let onContinueClick: () -> Void`); state lives at the top (`RootView`).
- Prefer modern APIs: `async/await`, `.formatted(...)`, `foregroundStyle`, `@Observable` instead of `ObservableObject`.
- UI text in English.

## Build

Open and run from Xcode (`Potalo.xcodeproj`, scheme `Potalo`). From the terminal:

```bash
xcodebuild -project Potalo.xcodeproj -scheme Potalo -destination 'generic/platform=iOS Simulator' build
```

There are no tests yet.

## Rules

- Don't commit unless asked.
- Don't add dependencies (SPM, CocoaPods) without asking.
