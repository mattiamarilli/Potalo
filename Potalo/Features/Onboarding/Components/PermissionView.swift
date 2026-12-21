//
//  ContentView.swift
//  Potalo
//

import SwiftUI

struct PermissionView: View {
    let onCTAClick: () -> Void
    let title: String
    let subtitle: String
    let rows: [PermissionRowContent]
    let callToActionText: String
    let footNote: String

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 40) {
                VStack(spacing: 10) {
                    Text(title).font(.largeTitle).fontWeight(
                        .bold
                    )
                    Text(
                        subtitle

                    ).font(.body).multilineTextAlignment(.center)
                        .foregroundStyle(
                            .secondary
                        )
                }
                VStack(alignment: .leading, spacing: 30) {
                    ForEach(rows) { permissionRow in
                        PermissionRowView(
                            leadingType: permissionRow.leadingItem,
                            headline: permissionRow.headline,
                            subheadline:
                                permissionRow.subheadline
                        )
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer()

            VStack {
                Text(
                    "Your photos stay on your iPhone. Analysis happens on device and nothing is uploaded."
                ).font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button {
                    onCTAClick()
                } label: {
                    Text(callToActionText).frame(maxWidth: .infinity)
                        .fontWeight(
                            .semibold
                        )
                }.buttonStyle(.bordered).controlSize(.large).tint(.blue)
                Text(footNote)
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

        }.padding(.horizontal, 32)
    }

}

#Preview {
    PermissionView(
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
