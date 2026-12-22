# Potalo

An iOS app that analyzes your photo library on device and finds **duplicates**, **screenshots**, **similar photos** and **bad shots**, then lets you decide what to delete. Nothing is uploaded and nothing is deleted without your confirmation.

## Status

- Welcome screen and photo permission request: done
- "Photo Access Is Off" screen with a link to Settings: done
- "Potalo Analysis" home screen (all states, with previews): done
- Screenshots: real count, size and thumbnail from PhotoKit: done
- Screenshots screen: grid by month with selection, Delete (to Recently Deleted): done
- Results stay in sync when photos change in other apps: done
- Duplicates: exact copies (same file, SHA-256), oldest marked Keep, deletable: done
- Similar Photos: same scene shot in sequence (Vision feature print), best shot by Vision's aesthetics score: done
- Bad Shots: blurry (Laplacian), shaky (edge directions), too dark / too bright (Core Image histogram), unappealing and uninteresting (Vision aesthetics): done
- Settings screen: categories to look for, similar photos sensitivity, automatic analysis of new photos: done (analysis while charging, help and privacy policy: to do)
- Persistence: results and per-photo analysis are saved on device; at launch only new and edited photos are analyzed, and the Home shows "Checking new photos": done

## Requirements

- Xcode with the iOS 27.2 SDK or later
- Swift 6
- [SwiftLint](https://github.com/realm/SwiftLint), only to work on the code: `brew install swiftlint`, then run `swiftlint` from this folder
- swift-format, included in Xcode: `xcrun swift-format format --in-place --parallel --recursive Potalo`
- No third-party dependencies (only Apple frameworks: SwiftUI, Photos, Vision, Core Image, CryptoKit, SwiftData)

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
│   ├── PotaloApp.swift              entry point (@main)
│   ├── Route.swift                  the screens pushed on top of the Home
│   └── RootView.swift               picks the screen based on the photo permission
├── Features/
│   ├── Onboarding/
│   │   ├── WelcomeView.swift        onboarding
│   │   ├── PhotoAccessOffView.swift permission denied
│   │   └── Components/
│   │       ├── PermissionView.swift     layout shared by Welcome and Access Off
│   │       ├── PermissionRowView.swift  row with an icon or a number
│   │       ├── PhotoStackIllustrationView.swift  three-photo illustration (animated on Welcome)
│   │       └── IllustrationPhotoCardView.swift   one drawn photo of the illustration
│   ├── Home/
│   │   ├── HomeView.swift           "Potalo Analysis" screen (all states)
│   │   ├── Components/
│   │   │   ├── CategoryListView.swift     card that groups the category rows
│   │   │   ├── CategoryRowView.swift      category row (Duplicates, Screenshots…)
│   │   │   ├── ProgressCardView.swift     analysis progress card
│   │   │   ├── SpinnerView.swift          loader ring (custom on purpose)
│   │   │   ├── RecoverableSpaceView.swift big "4.2 GB" headline
│   │   │   ├── BreakdownBarView.swift     coloured bar: share of space per category
│   │   │   ├── HighlightRowButtonStyle.swift  grey background on the pressed row
│   │   │   └── EmptyLibraryView.swift     home content for an empty library
│   │   └── Models/
│   │       ├── LibraryAnalysis.swift      analysis model + sample data for previews
│   │       ├── AnalysisStatus.swift       analysis state (in progress, completed, updating, empty)
│   │       └── AnalysisCategory.swift     a found category and its type
│   ├── BadShots/
│   │   ├── BadShotsView.swift         grid of bad shots with their reason, filter segments, selection
│   │   └── Models/
│   │       ├── BadShot.swift          a photo and why it is a bad shot + samples
│   │       ├── BadShotReason.swift    blurry, shaky, dark, too bright, unappealing, uninteresting
│   │       └── BadShotFilter.swift    the segments above the grid
│   ├── PhotoGroups/
│   │   └── PhotoGroupsView.swift      groups of photos (Duplicates, Similar Photos), best marked Keep
│   ├── Settings/
│   │   ├── SettingsView.swift         settings form
│   │   └── Models/
│   │       ├── AnalysisSettings.swift           the user's choices, saved in UserDefaults
│   │       └── SimilarPhotosSensitivity.swift   low, medium, high
│   └── Screenshots/
│       ├── ScreenshotsView.swift      grid of screenshots by month, with selection
│       └── Models/
│           └── ScreenshotMonth.swift  screenshots grouped by month
├── Services/
│   ├── AnalysisFolder.swift       where the analysis is saved (Application Support/Analysis)
│   ├── AnalysisResults.swift      what was found, by category
│   ├── SavedResults.swift         results of the last analysis, saved as JSON
│   ├── AnalysisCache.swift        what is known about each photo, in memory
│   ├── AnalysisStore.swift        the same, saved with SwiftData (actor, off the main thread)
│   ├── PhotoAnalysisRecord.swift  SwiftData model: one row per photo
│   ├── PhotoLibraryHistory.swift  tells if the library changed while the app was closed
│   ├── LibraryAnalyzer.swift      runs the analysis, publishes LibraryAnalysis (@Observable)
│   ├── DuplicateScanner.swift     finds exact copies: same file size, then SHA-256
│   ├── SimilarPhotoScanner.swift  finds similar shots with Vision (feature print + aesthetics)
│   ├── BadShotScanner.swift       finds bad shots (Vision, Core Image, edge analysis)
│   ├── GreyImage.swift            grey pixels of a photo + Laplacian / Sobel edge measurements
│   ├── AnalysisImageLoader.swift  loads a small copy of a photo for the analyses
│   ├── PhotoAsset+PhotoKit.swift  builds a PhotoAsset from a PHAsset (file size)
│   ├── PhotoDeleter.swift         deletes photos with PhotoKit
│   ├── PhotoLibraryChanges.swift  notifies when the photo library changes (AsyncStream)
│   └── ScreenshotScanner.swift    finds screenshots and their size with PhotoKit
├── Shared/
│   ├── Design/
│   │   ├── Metrics.swift          sizes and delays shared by several screens
│   │   ├── Color+Hex.swift        colours from a hex number
│   │   └── Animation+Smooth.swift the app's main animation curve
│   ├── Models/
│   │   ├── PhotoAsset.swift       one library photo (id, date, size) + samples
│   │   └── PhotoGroup.swift       photos that belong together, best first + samples
│   └── Components/
│       ├── EntranceModifier.swift     entrance animations (.entrance(.rise/.popIn/…))
│       ├── PressableButtonStyle.swift button style that shrinks a little while pressed
│       ├── AssetThumbnailView.swift   thumbnail of a library photo
│       ├── SelectionBarView.swift     floating bar: selected count, size, Delete
│       ├── SelectablePhotoCellView.swift  selectable grid cell, optional badge ("Keep") and tag ("Blurry")
│       ├── PhotoGridSectionHeaderView.swift  section header of a results grid
│       ├── LargeTitleHeaderView.swift Home's large title + optional Settings button
│       ├── ScreenTitleToolbarModifier.swift  Back + title fixed in the navigation bar of pushed screens
│       ├── HeaderGlassButton.swift    round glass icon button of the header
│       └── EmptyStateCardView.swift   card for "Nothing Found" / "No Photos"
└── Resources/
    └── Assets.xcassets
```
