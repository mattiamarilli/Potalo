//
//  HighlightRowButtonStyle.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

/// Like the rows of a system `List`: the background turns grey while pressed.
struct HighlightRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color(.systemFill) : .clear)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == HighlightRowButtonStyle {
    /// Use it as `.buttonStyle(.highlightRow)`.
    static var highlightRow: HighlightRowButtonStyle { HighlightRowButtonStyle() }
}

#Preview {
    Button {
        print("Tapped")
    } label: {
        Text("Press and hold")
            .frame(maxWidth: .infinity)
            .padding()
    }
    .buttonStyle(.highlightRow)
}
