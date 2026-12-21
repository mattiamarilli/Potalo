//
//  PressableButtonStyle.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// Like `.plain`, but the label shrinks a little while pressed and springs back.
/// For tappable rows and grid cells; system buttons
/// (`.glass`, `.bordered`) already have their own pressed look.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.5), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    /// Use it as `.buttonStyle(.pressable)`.
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}

#Preview {
    Button {
        print("Tapped")
    } label: {
        Text("Press and hold")
            .padding()
            .background(.tint.opacity(0.15), in: .rect(cornerRadius: 16))
    }
    .buttonStyle(.pressable)
}
