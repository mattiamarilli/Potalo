//
//  PhotoGridSectionHeaderView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Header above a block of a results grid: a title on the left, details on the right
/// ("December 2026 ··· 8 photos", "Group 1 ··· 3 photos · Nov 12").
struct PhotoGridSectionHeaderView: View {
    let title: String
    /// `LocalizedStringKey`, so callers can use `^[…](inflect: true)` plurals.
    let detail: LocalizedStringKey

    var body: some View {
        HStack {
            Text(title)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(detail)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .padding(.horizontal, Metrics.textInset)
        .padding(.top, 16)
        .padding(.bottom, 2)
    }
}

#Preview {
    VStack {
        PhotoGridSectionHeaderView(title: "December 2026", detail: "^[8 photo](inflect: true)")
        PhotoGridSectionHeaderView(title: "Group 1", detail: "^[3 photo](inflect: true) · Nov 12")
    }
    .padding()
}
