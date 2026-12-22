//
//  WelcomeView.swift
//  Potalo
//
//  Created by Mattia Marilli on 15/12/2026.
//

import SwiftUI

struct WelcomeView: View {
    let onContinueClick: () -> Void
    let title = "Welcome to Potalo"
    let subtitle = "Choose a set of photos, run an analysis, and decide what to keep."
    let featureRows = [
        PermissionRowContent(
            leadingItem: .icon(name: "square.on.square"),
            headline: "Duplicates & Similar Photos",
            subheadline: "Find repeated shots and keep the best one."
        ),
        PermissionRowContent(
            leadingItem: .icon(name: "minus.circle"),
            headline: "Bad Shots",
            subheadline: "Blurry, shaky or too dark."
        ),
        PermissionRowContent(
            leadingItem: .icon(name: "iphone"),
            headline: "Screenshots",
            subheadline: "The ones you no longer need."
        ),
    ]
    let callToAction = "Continue"
    let footNote = "You’ll be asked to allow access to your photos."

    var body: some View {
        PermissionView(
            illustration: .welcome,
            onCTAClick: onContinueClick,
            title: title,
            subtitle: subtitle,
            rows: featureRows,
            callToActionText: callToAction,
            footNote: footNote
        )
    }

}

#Preview {
    WelcomeView(onContinueClick: { print("Continue") })
}
