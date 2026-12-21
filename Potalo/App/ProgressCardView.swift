//
//  ProgressCardView.swift
//  Potalo
//
//  Created by Mattia Marilli on 18/12/2026.
//

import SwiftUI

struct ProgressCardView: View {
    let headline: String
    let description: String
    let progress: Double
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(headline).font(.headline)
                Spacer()

                Text(
                    (progress.formatted(
                        .percent.precision(.fractionLength(0))
                    ))
                ).font(.body)
                    .foregroundStyle(
                        .secondary
                    )
            }
            if progress < 1 { ProgressView(value: progress) }
            Text(
                description
            ).font(.caption)
                .foregroundStyle(
                    .secondary
                )
        }.padding(13).background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 10)
        )
    }
}

#Preview {
    ProgressCardView(
        headline: "Analisi in corso",
        description:
            "Stiamo analizzando i tuoi contenuti. Potrai visualizzare i risultati al termine dell'operazione.",
        progress: 0.65,
    )
}

#Preview {
    ProgressCardView(
        headline: "Analisi in corso",
        description:
            "Stiamo analizzando i tuoi contenuti. Potrai visualizzare i risultati al termine dell'operazione.",
        progress: 1,
    )
}
