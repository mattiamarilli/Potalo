//
//  Animation+Smooth.swift
//  Potalo
//
//  Created by Mattia Marilli on 22/12/2026.
//

import SwiftUI

extension Animation {
    /// The app's main curve, `cubic-bezier(.2, .8, .2, 1)`: starts fast, settles slowly.
    static func smoothOut(duration: Double) -> Animation {
        .timingCurve(0.2, 0.8, 0.2, 1, duration: duration)
    }
}
