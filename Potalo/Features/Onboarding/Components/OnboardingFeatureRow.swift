//
//  OnboardingFeatureRow.swift
//  Potalo
//

import SwiftUI

struct OnboardingFeatureRow: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(.tint)
                .frame(width: 32, height: 32)
                .padding(.top, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingFeatureRow(
        symbol: "square.on.square",
        title: "Duplicates & Similar Photos",
        message: "Find repeated shots and keep the best one."
    )
    .padding()
}
