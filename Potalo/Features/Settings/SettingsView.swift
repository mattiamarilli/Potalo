//
//  SettingsView.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

struct SettingsView: View {
    @Binding var settings: AnalysisSettings
    /// "Full access" or "Limited access".
    let photoAccess: String

    private let swatchSize: CGFloat = 28
    private let swatchCornerRadius: CGFloat = 7

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("Photo access", value: photoAccess)
            } header: {
                Text("Photo library")
            } footer: {
                Text("To change this, open Settings on your iPhone and choose Photos.")
            }

            Section {
                Toggle("Analyze new photos automatically", isOn: $settings.analyzesNewPhotosAutomatically)
            } header: {
                Text("Analysis")
            } footer: {
                Text("When this is off, new photos are checked the next time you open Potalo.")
            }

            Section {
                ForEach(CategoryType.allCases, id: \.self) { category in
                    Toggle(isOn: isEnabled(category)) {
                        Label {
                            Text(category.title)
                        } icon: {
                            RoundedRectangle(cornerRadius: swatchCornerRadius)
                                .fill(category.color)
                                .frame(width: swatchSize, height: swatchSize)
                        }
                    }
                    // At least one stays on: with none there would be nothing to analyze.
                    .disabled(settings.enabledCategories == [category])
                }
            } header: {
                Text("Look for")
            } footer: {
                Text("Turn off a category to hide it from Home and skip it during analysis.")
            }

            Section {
                Picker("Similar photos sensitivity", selection: $settings.similarPhotosSensitivity) {
                    ForEach(SimilarPhotosSensitivity.allCases, id: \.self) { sensitivity in
                        Text(sensitivity.title)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!settings.enabledCategories.contains(.similarPhotos))
            } header: {
                Text("Similar photos sensitivity")
            } footer: {
                Text("Higher finds more similar photos, but more of them may be loose matches.")
            }

            Section {
                LabeledContent("Always ask before deleting") {
                    Image(systemName: "lock")
                        .accessibilityLabel("Always on")
                }
            } header: {
                Text("Deleting")
            } footer: {
                Text("Deleted photos stay in Recently Deleted for 30 days, so you can still get them back.")
            }

            Section("About") {
                LabeledContent("Version", value: appVersion)
            }
        }
        .screenTitleToolbar("Settings")
    }

    /// A Toggle needs a `Binding<Bool>`: this one reads and writes the category in the set.
    private func isEnabled(_ category: CategoryType) -> Binding<Bool> {
        Binding(
            get: { settings.enabledCategories.contains(category) },
            set: { isOn in
                if isOn {
                    settings.enabledCategories.insert(category)
                } else {
                    settings.enabledCategories.remove(category)
                }
            }
        )
    }
}

#Preview {
    // `@Previewable`: state inside a preview, so the controls work.
    @Previewable @State var settings = AnalysisSettings()

    NavigationStack {
        SettingsView(settings: $settings, photoAccess: "Full access")
    }
}
