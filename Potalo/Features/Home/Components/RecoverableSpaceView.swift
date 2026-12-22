//
//  RecoverableSpaceView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// The big "4.2 GB" headline at the top of the Home, with a caption below.
struct RecoverableSpaceView: View {
    let bytes: Int64
    let caption: String

    private var formattedBytes: String {
        // With 0 bytes the default style says "Zero KB": we want "0 MB".
        if bytes == 0 {
            bytes.formatted(
                .byteCount(style: .file, allowedUnits: .mb, spellsOutZero: false)
            )
        } else {
            bytes.formatted(.byteCount(style: .file))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(formattedBytes)
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(bytes > 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiaryLabel)))
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Metrics.textInset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("With results") {
    RecoverableSpaceView(
        bytes: 4_232_000_000,
        caption: "found so far across your library. Nothing is deleted without your confirmation."
    )
    .padding()
}

#Preview("Nothing found") {
    RecoverableSpaceView(
        bytes: 0,
        caption: "found so far across your library."
    )
    .padding()
}
