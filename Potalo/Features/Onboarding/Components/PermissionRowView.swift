//
//  FeatureRowView.swift
//  Potalo
//
//  Created by Mattia Marilli on 11/12/2026.
//

import SwiftUI

enum PermissionRowLeading {
    case icon(name: String)
    case number(value: Int)
}

struct PermissionRowContent: Identifiable {
    let id = UUID()
    let leadingItem: PermissionRowLeading
    let headline: String
    let subheadline: String
}

struct PermissionRowView: View {
    let leadingType: PermissionRowLeading
    let headline: String
    let subheadline: String
    /// `false` hides the icon; when it turns `true` the icon draws its lines,
    /// after `iconDrawDelay` seconds.
    var isIconDrawn = true
    var iconDrawDelay = 0.0

    var body: some View {

        HStack(alignment: .top, spacing: 20) {
            switch leadingType {
            case .icon(let name):
                ZStack {
                    // Invisible copy: keeps the icon's space while it isn't drawn yet.
                    icon(name).hidden()
                    if isIconDrawn {
                        // Draws the symbol's strokes when it is inserted.
                        icon(name).transition(.symbolEffect(.drawOn))
                    }
                }
                .animation(.easeOut(duration: 0.8).delay(iconDrawDelay), value: isIconDrawn)
            case .number(let value):
                Text("\(value)")
                    .font(.system(size: 17))
                    .fontWeight(.semibold)
                    .foregroundStyle(.tint)
                    .frame(width: 34, height: 34)
                    .background(.tint.opacity(0.2), in: Circle())
            }

            VStack(alignment: .leading) {
                Text(headline).font(.headline)
                Text(
                    subheadline
                ).font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 23))
            .foregroundStyle(.tint)
            .accessibilityHidden(true)
    }
}

#Preview {
    PermissionRowView(
        leadingType: .number(value: 1),
        headline: "Headline",
        subheadline: "Subheadline"
    )
}
