//
//  ScreenTitleToolbarModifier.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Header of a pushed screen (Screenshots, Duplicates…): the round
/// Back button and a large title on the same row.
///
/// Both live in the system navigation bar, not in the scrolling content, so:
/// - they stay at the top while the content scrolls under them;
/// - the Back button is the system one (round glass), and swiping from the left
///   edge goes back. Hiding the navigation bar would turn that gesture off.
struct ScreenTitleToolbarModifier: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            // The system's large title, on the left, on the same row as Back.
            // (A plain `Text` in a toolbar item gets too little width and is cut to "S…".)
            .toolbarTitleDisplayMode(.inlineLarge)
            // Back button with just the chevron, without the previous screen's name.
            .toolbarRole(.editor)
    }
}

extension View {
    /// Shows `title` next to the Back button, fixed at the top of a pushed screen.
    func screenTitleToolbar(_ title: String) -> some View {
        modifier(ScreenTitleToolbarModifier(title: title))
    }
}

#Preview {
    NavigationStack {
        Text("Home")
            .navigationDestination(isPresented: .constant(true)) {
                ScrollView {
                    ForEach(0..<40) { index in
                        Text("Row \(index)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                    }
                }
                .background(Color(.systemGroupedBackground))
                .screenTitleToolbar("Similar Photos")
            }
    }
}
