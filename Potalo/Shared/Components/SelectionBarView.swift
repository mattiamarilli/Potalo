//
//  SelectionBarView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Floating glass bar at the bottom of a results screen:
/// how many photos are selected, how much space they take, and Delete.
struct SelectionBarView: View {
    let selectedCount: Int
    let selectedBytes: Int64
    var isDeleting = false
    let onDeleteClick: () -> Void

    /// Entrance: the bar slides up from the bottom.
    @State private var hasAppeared = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("^[\(selectedCount) Photo](inflect: true)")
                    .font(.headline)
                Text(selectedBytes.formatted(.byteCount(style: .file)))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            // `.destructive` makes the bordered button red.
            Button(role: .destructive, action: onDeleteClick) {
                Text("Delete")
                    // Keeps its width while the spinner is shown on top.
                    .opacity(isDeleting ? 0 : 1)
                    .overlay {
                        if isDeleting {
                            ProgressView()
                        }
                    }
            }
            .fontWeight(.semibold)
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(selectedCount == 0 || isDeleting)
        }
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .entrance(.slideUp, delay: 0.6, isVisible: hasAppeared)
        .onAppear { hasAppeared = true }
    }
}

#Preview {
    VStack {
        Spacer()
        SelectionBarView(selectedCount: 1_204, selectedBytes: 2_100_000_000, onDeleteClick: {})
        SelectionBarView(selectedCount: 12, selectedBytes: 21_000_000, isDeleting: true, onDeleteClick: {})
        SelectionBarView(selectedCount: 0, selectedBytes: 0, onDeleteClick: {})
    }
    .background(Color(.systemGroupedBackground))
}
