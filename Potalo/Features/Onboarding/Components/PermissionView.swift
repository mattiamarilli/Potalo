//
//  PermissionView.swift
//  Potalo
//

import SwiftUI

/// Layout shared by Welcome and Photo Access Off: the photo illustration, a title,
/// a few rows, and a button at the bottom. On appear the text comes in from below,
/// one block after the other.
struct PermissionView: View {
    let illustration: PhotoStackIllustrationView.Style
    let onCTAClick: () -> Void
    let title: String
    let subtitle: String
    let rows: [PermissionRowContent]
    let callToActionText: String
    let footNote: String

    @State private var hasAppeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            // The free space goes above the illustration and below the rows,
            // so illustration and title stay close and centered together.
            Spacer(minLength: 0)

            PhotoStackIllustrationView(style: illustration)
                .padding(.bottom, 20)

            VStack(spacing: 40) {
                VStack(spacing: 10) {
                    Text(title)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                        .entrance(.fadeUp, isVisible: hasAppeared)
                    Text(subtitle)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .entrance(.fadeUp, delay: 0.1, isVisible: hasAppeared)
                }
                VStack(alignment: .leading, spacing: 30) {
                    // `enumerated()` gives the position too, to delay each row a bit more.
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        PermissionRowView(
                            leadingType: row.leadingItem,
                            headline: row.headline,
                            subheadline: row.subheadline,
                            // Icons draw themselves a moment after their row comes in.
                            isIconDrawn: hasAppeared || reduceMotion,
                            iconDrawDelay: 0.4 + 0.12 * Double(index)
                        )
                        .entrance(.fadeUp, delay: 0.25 + 0.12 * Double(index), isVisible: hasAppeared)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 24)

            VStack {
                Text("Your photos stay on your iPhone. Analysis happens on device and nothing is uploaded.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button {
                    onCTAClick()
                } label: {
                    Text(callToActionText)
                        .frame(maxWidth: .infinity)
                        .fontWeight(.semibold)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .tint(.blue)
                Text(footNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .entrance(.fadeUp, delay: 0.65, isVisible: hasAppeared)
        }
        .padding(.horizontal, 32)
        .onAppear { hasAppeared = true }
    }
}

#Preview {
    PermissionView(
        illustration: .welcome,
        onCTAClick: { print("Continue Clicked") },
        title: "Title",
        subtitle: "Subtitle",
        rows: [
            PermissionRowContent(
                leadingItem: .icon(name: "square.on.square"),
                headline: "Duplicates & Similar Photos",
                subheadline: "Find repeated shots and keep the best one."
            )
        ],
        callToActionText: "Call to Action",
        footNote: "Footnote"
    )
}
