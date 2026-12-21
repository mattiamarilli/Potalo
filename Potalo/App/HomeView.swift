//
//  HomeView.swift
//  Potalo
//
//  Created by Mattia Marilli on 14/12/2026.
//

import SwiftUI

struct HomeView: View {

    let libraryAnalysis: LibraryAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Analysis").font(.largeTitle).fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 5) {
                Text(
                    libraryAnalysis.totalBytes.formatted(
                        .byteCount(style: .file)
                    )
                ).font(.system(size: 48)).fontWeight(.bold).foregroundStyle(
                    .tint
                )
                Text(
                    "found so far across your library. Nothing is deleted without your confirmation."
                ).font(.subheadline)
                    .foregroundStyle(
                        .secondary
                    )

            }

            switch libraryAnalysis.status {
            case .completed(let analysedCount, let totalCount):
                if let progress = libraryAnalysis.status.progress {
                    ProgressCardView(
                        headline: "Analysis complete",
                        description:
                            "\(totalCount) photos analyzed · Updated just now.",
                        progress: progress
                    )
                }
            case .inProgress(let analysedCount, let totalCount):
                if let progress = libraryAnalysis.status.progress {
                    ProgressCardView(
                        headline: "Analyzing your library",
                        description:
                            "\(analysedCount) of \(totalCount) photos · Newest first. Continues while your iPhone is charging.",
                        progress: progress
                    )
                }
            case .emptyLibrary:
                EmptyView()
            }
            Spacer()

        }.frame(maxWidth: .infinity, alignment: .leading).padding(
            .horizontal,
            20
        ).background(Color(.systemGroupedBackground))

    }

}

#Preview {
    HomeView(
        libraryAnalysis: LibraryAnalysis.sampleInProgress
    )
}
