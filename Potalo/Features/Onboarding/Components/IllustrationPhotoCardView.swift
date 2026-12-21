//
//  IllustrationPhotoCardView.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import SwiftUI

/// One drawn "photo" of the onboarding illustration: sky, sun, a hill and a meadow,
/// in a white frame with a shadow. Not a real photo: it is drawn with shapes.
struct IllustrationPhotoCardView: View {
    /// Moves the hill and the sun to the right, so the three photos look like
    /// slightly different shots of the same scene.
    var sceneShift: CGFloat = 0
    var isBlurred = false
    var isGrayscale = false
    var shadowOpacity = 0.16

    var body: some View {
        Canvas { context, _ in
            // The points below are in a 110 × 138 box; the canvas has exactly that size.
            context.fill(Path(CGRect(x: 0, y: 0, width: 110, height: 138)), with: .color(Self.sky))

            let sunX = 71 + sceneShift
            context.fill(
                Path(ellipseIn: CGRect(x: sunX - 13, y: 23, width: 26, height: 26)),
                with: .color(Self.sun)
            )

            var hill = Path()
            hill.move(to: CGPoint(x: -10, y: 108))
            hill.addLine(to: CGPoint(x: 25 + sceneShift, y: 62))
            hill.addLine(to: CGPoint(x: 71 + sceneShift, y: 108))
            hill.addLine(to: CGPoint(x: 120, y: 82))
            hill.addLine(to: CGPoint(x: 120, y: 138))
            hill.addLine(to: CGPoint(x: -10, y: 138))
            hill.closeSubpath()
            context.fill(hill, with: .color(Self.hill))

            var meadow = Path()
            meadow.move(to: CGPoint(x: -10, y: 118))
            meadow.addQuadCurve(to: CGPoint(x: 120, y: 120), control: CGPoint(x: 38 + sceneShift, y: 90))
            meadow.addLine(to: CGPoint(x: 120, y: 138))
            meadow.addLine(to: CGPoint(x: -10, y: 138))
            meadow.closeSubpath()
            context.fill(meadow, with: .color(Self.meadow))
        }
        .frame(width: 110, height: 138)
        .blur(radius: isBlurred ? 1.6 : 0)
        .clipShape(.rect(cornerRadius: 10, style: .continuous))
        .grayscale(isGrayscale ? 1 : 0)
        .padding(5)
        .background(.white, in: .rect(cornerRadius: 15, style: .continuous))
        .shadow(color: .black.opacity(shadowOpacity), radius: 12, y: 8)
        .accessibilityHidden(true)
    }

    private static let sky = Color(red: 167 / 255, green: 196 / 255, blue: 217 / 255)     // #A7C4D9
    private static let sun = Color(red: 246 / 255, green: 222 / 255, blue: 141 / 255)     // #F6DE8D
    private static let hill = Color(red: 143 / 255, green: 181 / 255, blue: 154 / 255)    // #8FB59A
    private static let meadow = Color(red: 94 / 255, green: 140 / 255, blue: 114 / 255)   // #5E8C72
}

#Preview {
    HStack(spacing: 20) {
        IllustrationPhotoCardView()
        IllustrationPhotoCardView(sceneShift: 15, isBlurred: true)
        IllustrationPhotoCardView(sceneShift: 7, isGrayscale: true)
    }
    .padding()
}
