//
//  PhotoAccessOffView.swift
//  Potalo
//
//  Created by Mattia Marilli on 15/12/2026.
//

import SwiftUI

struct PhotoAccessOffView: View {
    let onOpenSettingsClick: () -> Void
    let title = "Photo Access Is Off"
    let subtitle = "Potalo needs access to your photos to find duplicates and bad shots. You can turn it on in Settings."
    let permissionIstructionRows = [
        PermissionRowContent(
            leadingItem: .number(value: 1),
            headline: "Open Settings",
            subheadline: "Tap the button below."
        ),
        PermissionRowContent(
            leadingItem: .number(value: 2),
            headline: "Tap Photos",
            subheadline: "You’ll find it under Potalo."
        ),
        PermissionRowContent(
            leadingItem: .number(value: 3),
            headline: "Allow access",
            subheadline: "Choose Full Access or Limited Access."
        ),
    ]
    let callToAction = "Open Settings"
    let footNote = "When you come back, Potalo picks up where you left off."

    var body: some View {
        PermissionView(
            illustration: .locked,
            onCTAClick: onOpenSettingsClick,
            title: title,
            subtitle: subtitle,
            rows: permissionIstructionRows,
            callToActionText: callToAction,
            footNote: footNote
        )
    }

}

#Preview {
    PhotoAccessOffView(onOpenSettingsClick: { print("Open Settings") })
}
