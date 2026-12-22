//
//  GreyImage.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import CoreGraphics

/// A photo turned into grey pixels (0 = black … 255 = white), one byte each,
/// row after row. Used by `BadShotScanner` to look at the edges.
nonisolated struct GreyImage {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    /// Draws `image` into a grey bitmap of the same size. `nil` if it is too small
    /// (the edge filters need at least 3 × 3 pixels) or can't be drawn.
    init?(_ image: CGImage) {
        let width = image.width
        let height = image.height
        guard width >= 3, height >= 3 else { return nil }

        var pixels = [UInt8](repeating: 0, count: width * height)
        let isDrawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width,
                    space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                )
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard isDrawn else { return nil }

        self.width = width
        self.height = height
        self.pixels = pixels
    }

    /// Two numbers about the edges, computed in one pass over the pixels.
    ///
    /// - `sharpness`: variance of the **Laplacian**. The Laplacian of a pixel is
    ///   "its 4 neighbours minus 4 times itself": near 0 on flat areas, large on sharp
    ///   edges. A sharp photo has many large values (high variance); an out-of-focus
    ///   one has only small values (low variance).
    /// - `directionality`: from the **Sobel** gradients (how fast the brightness changes
    ///   left-right and up-down). In a normal photo edges go every way; when the camera
    ///   moves, details are smeared along the movement, so most edges point one way.
    ///   0 = no preferred direction … 1 = all edges in one direction.
    func edgeMeasurements() -> (sharpness: Double, directionality: Double) {
        var laplacianSum = 0.0
        var laplacianSquares = 0.0
        // Structure tensor: the sums that say how the gradients are oriented.
        var gxx = 0.0
        var gyy = 0.0
        var gxy = 0.0

        pixels.withUnsafeBufferPointer { p in
            for y in 1..<(height - 1) {
                for x in 1..<(width - 1) {
                    let i = y * width + x
                    let up = i - width
                    let down = i + width

                    let center = Int(p[i])
                    let laplacian = Int(p[i - 1]) + Int(p[i + 1]) + Int(p[up]) + Int(p[down]) - 4 * center
                    laplacianSum += Double(laplacian)
                    laplacianSquares += Double(laplacian * laplacian)

                    let gx =
                        (Int(p[up + 1]) + 2 * Int(p[i + 1]) + Int(p[down + 1]))
                        - (Int(p[up - 1]) + 2 * Int(p[i - 1]) + Int(p[down - 1]))
                    let gy =
                        (Int(p[down - 1]) + 2 * Int(p[down]) + Int(p[down + 1]))
                        - (Int(p[up - 1]) + 2 * Int(p[up]) + Int(p[up + 1]))
                    gxx += Double(gx * gx)
                    gyy += Double(gy * gy)
                    gxy += Double(gx * gy)
                }
            }
        }

        let count = Double((width - 2) * (height - 2))
        let mean = laplacianSum / count
        let sharpness = laplacianSquares / count - mean * mean

        // (largest - smallest) / (largest + smallest) of the tensor's two eigenvalues.
        let total = gxx + gyy
        let directionality =
            total > 0
            ? ((gxx - gyy) * (gxx - gyy) + 4 * gxy * gxy).squareRoot() / total
            : 0

        return (sharpness, directionality)
    }
}
