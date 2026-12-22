# AGENTS.md

## Context

Potalo is a SwiftUI iOS app that finds duplicates, screenshots, similar photos and bad shots in the photo library, entirely on device. Overview and structure are in [README.md](README.md).

## Stack and conventions

- **Use standard Swift and SwiftUI as much as possible.** Prefer built-in components, modifiers, system styles and Apple frameworks over custom implementations: they are simpler, look native, and come with accessibility, Dynamic Type and dark mode for free. Write custom code only when the standard API can't do the job.
- **Extract reusable components.** When a piece of UI is repeated, or is self-contained enough to stand on its own, make it a separate View (e.g. `PermissionRowView`, `ProgressCardView`, `CategoryRowView`) instead of duplicating code or growing a single large `body`.
- Swift 6, SwiftUI, deployment target iOS 27.2. No third-party dependencies.
- Apple frameworks: Photos (PhotoKit), Vision, Core Image, CryptoKit; later SwiftData.
- One type per file, file named after the type.
- Code is organized **by feature**:
  - `Potalo/App/`: app entry point and `RootView`.
  - `Potalo/Features/<Feature>/`: one folder per screen or flow (`Onboarding`, `Home`, `Screenshots`, `PhotoGroups`, `BadShots`, later `Settings`…), with the main views at its root, plus `Components/` for views used only by that feature and `Models/` for its data types.
  - `Potalo/Services/`: non-UI logic (PhotoKit queries, analysis), e.g. `LibraryAnalyzer`, `ScreenshotScanner`, `BadShotScanner`.
  - `Potalo/Shared/Models/`: data types used by more than one feature (e.g. `PhotoAsset`).
  - `Potalo/Shared/Components/`: generic views that don't belong to a single feature (e.g. `LargeTitleHeaderView`, `EmptyStateCardView`). A view specific to one feature stays in that feature's `Components/`.
  - `Potalo/Shared/Design/`: shared sizes, colours and animation curves.
  - `Potalo/Resources/`: assets.
- Every View has at least one `#Preview`, with sample data where needed (e.g. `LibraryAnalysis.sampleInProgress`). Sample data is for previews only: the app shows real data.
- **No unexplained numbers.** Values shared by several views live in `Potalo/Shared/Design/` (`Metrics`, `Color(hex:)`, `.smoothOut`); a value that is used twice in a file, is derived from another, or whose meaning isn't obvious gets a named constant in its type. A one-off `spacing` or `padding` can stay inline: the modifier already names it.
- Views receive data and callbacks as properties (`let onContinueClick: () -> Void`); state lives at the top (`RootView`).
- Prefer modern APIs: `async/await`, `.formatted(...)`, `foregroundStyle`, `@Observable` instead of `ObservableObject`.
- UI text in English.

## Build

Open and run from Xcode (`Potalo.xcodeproj`, scheme `Potalo`). From the terminal:

```bash
xcodebuild -project Potalo.xcodeproj -scheme Potalo -destination 'generic/platform=iOS Simulator' build
```

Format with swift-format, included in Xcode (settings in `.swift-format`):

```bash
xcrun swift-format format --in-place --parallel --recursive Potalo
```

Lint with [SwiftLint](https://github.com/realm/SwiftLint) (`brew install swiftlint`; rules in `.swiftlint.yml`):

```bash
swiftlint
```

`swiftlint --fix` corrects the simple ones by itself.

There are no tests yet.

## Rules

- Don't commit unless asked.
- After changing Swift code, run swift-format, then `swiftlint`, and fix what it reports. Don't silence a rule without saying why.
- Don't add dependencies (SPM, CocoaPods) without asking.
- Never run or test the app in the iOS Simulator: the user does that. Verify changes with the `xcodebuild` build only.
