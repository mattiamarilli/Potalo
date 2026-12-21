//
//  ScreenshotSectionHeaderView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Month header above a block of the grid: "December 2026 ··· 8 photos".
struct ScreenshotSectionHeaderView: View {
    let title: String
    let photoCount: Int

    var body: some View {
        HStack {
            Text(title)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text("^[\(photoCount) photo](inflect: true)")
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .padding(.horizontal, 4)
        .padding(.top, 16)
        .padding(.bottom, 2)
    }
}

#Preview {
    ScreenshotSectionHeaderView(title: "December 2026", photoCount: 8)
        .padding()
}
