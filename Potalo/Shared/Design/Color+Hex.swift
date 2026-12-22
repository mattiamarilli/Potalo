//
//  Color+Hex.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

nonisolated extension Color {
    /// A colour from a hex number: `Color(hex: 0x3D8BD9)`.
    init(hex: UInt32) {
        // Two hex digits per channel: shift the channel to the end, keep its 8 bits.
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
