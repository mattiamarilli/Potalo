//
//  AppBackgroundView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Screen background: a soft vertical gradient
/// (blue → lilac → mint → system grey). It doesn't move.
/// Use it with `.background { AppBackgroundView() }`.
struct AppBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            if colorScheme == .dark {
                // The gradient is light only: in Dark Mode keep the system background,
                // so text and cards stay readable.
                Color(.systemGroupedBackground)
            } else {
                LinearGradient(
                    stops: [
                        .init(color: Color(red: 214 / 255, green: 230 / 255, blue: 255 / 255), location: 0),     // #D6E6FF
                        .init(color: Color(red: 230 / 255, green: 225 / 255, blue: 250 / 255), location: 0.36),  // #E6E1FA
                        .init(color: Color(red: 225 / 255, green: 240 / 255, blue: 238 / 255), location: 0.68),  // #E1F0EE
                        .init(color: Color(red: 242 / 255, green: 242 / 255, blue: 247 / 255), location: 1),     // #F2F2F7
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        // Also behind the status bar and the home indicator.
        .ignoresSafeArea()
    }
}

#Preview("Light") {
    AppBackgroundView()
}

#Preview("Dark") {
    AppBackgroundView()
        .preferredColorScheme(.dark)
}
