# Potalo

An iOS app that analyzes your photo library on device and finds **duplicates**, **screenshots**, **similar photos** and **bad shots**, then lets you decide what to delete. Nothing is uploaded and nothing is deleted without your confirmation.

## Status

- Welcome screen and photo permission request: done
- "Photo Access Is Off" screen with a link to Settings: done
- "Analysis" home screen with sample data: in progress
- Real analysis with PhotoKit and Vision, deletion, persistence: to do

## Requirements

- Xcode with the iOS 27.2 SDK or later
- Swift 6
- No third-party dependencies (only SwiftUI, Photos, and later Vision and SwiftData)

## Running

1. Open `Potalo.xcodeproj` in Xcode.
2. Pick an iPhone simulator and press Run (⌘R).
3. On first launch you see the Welcome screen; "Continue" shows the system alert for photo access.

To see the Welcome screen again after granting access, delete the app from the simulator (or use *Device → Erase All Content and Settings*).

Every screen has a `#Preview`, so you can also view it in the Xcode canvas without running the app.

## Structure

```
Potalo/
├── App/
│   ├── PotaloApp.swift          entry point (@main)
│   ├── RootView.swift           picks the screen based on the photo permission
│   ├── WelcomeView.swift        onboarding
│   ├── PhotoAccessOffView.swift permission denied
│   ├── PermissionView.swift     layout shared by Welcome and Access Off
│   ├── PermissionRowView.swift  row with an icon or a number
│   ├── HomeView.swift           "Analysis" screen
│   ├── ProgressCardView.swift   analysis progress card
│   ├── CategoryRowView.swift    category row (Duplicates, Screenshots…)
│   ├── LibraryAnalysis.swift    analysis model + sample data
│   ├── AnalysisStatus.swift     analysis state (in progress, completed, empty)
│   └── AnalysisCategory.swift   a found category and its type
└── Resources/
    └── Assets.xcassets
```
