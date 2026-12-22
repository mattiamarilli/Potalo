//
//  BadShotScanner.swift
//  Potalo
//
//  Created by Mattia Marilli on 21/12/2026.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import Photos
import Vision

/// Finds bad shots: photos that are blurry, shaky, too dark, too bright, unappealing
/// or uninteresting. Each photo is measured once, on a small copy (512 px):
///
/// | Check          | How                                                        |
/// |----------------|------------------------------------------------------------|
/// | Unappealing    | Vision aesthetics score (`overallScore`)                   |
/// | Uninteresting  | Vision aesthetics `isUtility` (receipts, documents…)       |
/// | Blurry         | Variance of the Laplacian: few sharp edges = out of focus  |
/// | Too dark       | Core Image luminance histogram: mostly black               |
/// | Too bright     | Core Image luminance histogram: mostly white               |
/// | Shaky          | Edge directions: soft edges, all smeared the same way      |
///
/// The measurements are cached; the thresholds that turn them into reasons are applied
/// on every scan, so changing a threshold needs no new measurement.
nonisolated enum BadShotScanner {

    /// What was measured on one photo. Raw numbers, not yet judged.
    struct Measurements: Codable, Sendable {
        /// Vision, -1 (bad) … 1 (good). `nil` if Vision failed.
        var aestheticsScore: Float?
        var isUtility = false
        /// Variance of the Laplacian on the grey image: high = sharp details.
        var sharpness: Double
        /// 0 = edges go every way (normal photo) … 1 = all edges go one way (smeared).
        var edgeDirectionality: Double
        /// Average brightness, 0 (black) … 1 (white).
        var meanLuminance: Double
        /// Share of pixels that are nearly black / nearly white, 0 … 1.
        var darkShare: Double
        var brightShare: Double
    }

    /// Measurements by photo id: passed back in next time, so after a library change
    /// only new photos are measured.
    typealias Cache = [PhotoAsset.ID: Measurements]

    struct Result: Sendable {
        /// Newest first.
        let badShots: [BadShot]
        let cache: Cache
    }

    // MARK: Thresholds (found by trying: tune them on real photos)

    /// Below this, edges are too soft: blurry (or shaky, see below).
    private static let minSharpness = 60.0
    /// Soft edges that mostly go one way are a moved camera, not a missed focus.
    /// Shaky also allows a bit more sharpness: motion blur keeps edges along the movement.
    private static let maxShakySharpness = 150.0
    private static let minShakyDirectionality = 0.45
    /// Dark: dim on average, and most pixels nearly black.
    private static let maxDarkLuminance = 0.2
    private static let minDarkShare = 0.6
    /// Too bright: very light on average, or a large part burnt out to white.
    private static let minBrightLuminance = 0.85
    private static let minBrightShare = 0.3
    /// Vision's score goes from -1 to 1; well below 0 is a photo hardly anyone would keep.
    private static let maxAestheticsScore: Float = -0.3

    /// Longest side, in pixels, of the image that is measured. The sharpness limits
    /// above depend on this size: if it changes, check them again.
    private static let analysisImageSide: CGFloat = 512
    /// The histogram splits brightness into this many equal steps, from black to white.
    private static let histogramBinCount = 32
    /// The darkest steps, counted as dark: brightness below 5/32 ≈ 0.16.
    private static let darkBinCount = 5
    /// The brightest steps, counted as bright: brightness above 30/32 ≈ 0.94.
    private static let brightBinCount = 2

    /// `excludedIDs`: photos to leave out (already suggested for deletion by Duplicates
    /// or Similar Photos, so the same space isn't counted twice). Screenshots are skipped:
    /// they have their own category. New measurements are saved in `store` as they are made.
    /// `onProgress` gets how many photos have been checked, and how many of them measured.
    @concurrent
    static func scan(
        excluding excludedIDs: Set<PhotoAsset.ID>,
        cache oldCache: Cache,
        store: AnalysisStore?,
        onProgress: @MainActor @Sendable (_ checked: Int, _ analysed: Int) -> Void
    ) async -> Result {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) == 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let assets = PHAsset.fetchAssets(with: .image, options: options)

        // `NSNull` as working colour space: Core Image keeps the pixel values as they are
        // (no conversion to linear light), so 0.5 is a mid grey as the eye sees it.
        let context = CIContext(options: [.workingColorSpace: NSNull()])
        var cache = oldCache
        var badShots: [BadShot] = []
        var analysedCount = 0

        for index in 0..<assets.count {
            if Task.isCancelled { break }
            let asset = assets.object(at: index)
            let id = asset.localIdentifier
            guard !excludedIDs.contains(id) else { continue }

            if cache[id] == nil, let measurements = await measure(asset, context: context) {
                cache[id] = measurements
                await store?.save(measurements: measurements, for: asset)
                analysedCount += 1
                await onProgress(index + 1, analysedCount)
            }
            guard let measurements = cache[id] else { continue }

            let reasons = reasons(for: measurements)
            #if DEBUG
            // In Xcode's console: the numbers behind each verdict, to tune the thresholds.
            print(
                "Bad shot? \(reasons.map(\.tag)) sharpness \(Int(measurements.sharpness)) direction \(measurements.edgeDirectionality.formatted(.number.precision(.fractionLength(2)))) luminance \(measurements.meanLuminance.formatted(.number.precision(.fractionLength(2)))) dark \(measurements.darkShare.formatted(.percent.precision(.fractionLength(0)))) bright \(measurements.brightShare.formatted(.percent.precision(.fractionLength(0)))) aesthetics \(measurements.aestheticsScore.map { $0.formatted(.number.precision(.fractionLength(2))) } ?? "–") utility \(measurements.isUtility)  \(id)"
            )
            #endif
            if !reasons.isEmpty {
                badShots.append(BadShot(photo: PhotoAsset(asset), reasons: reasons))
            }
        }

        return Result(badShots: badShots, cache: cache)
    }

    /// Turns the numbers into reasons, most important first.
    private static func reasons(for measurements: Measurements) -> [BadShotReason] {
        var reasons: [BadShotReason] = []

        let isTooDark = measurements.meanLuminance < maxDarkLuminance && measurements.darkShare > minDarkShare
        // A dark photo has few edges anyway: don't also call it blurry or shaky.
        if !isTooDark {
            if measurements.sharpness < maxShakySharpness && measurements.edgeDirectionality > minShakyDirectionality {
                reasons.append(.shaky)
            } else if measurements.sharpness < minSharpness {
                reasons.append(.blurry)
            }
        }
        if isTooDark {
            reasons.append(.tooDark)
        }
        if measurements.meanLuminance > minBrightLuminance || measurements.brightShare > minBrightShare {
            reasons.append(.overexposed)
        }
        if let score = measurements.aestheticsScore, score < maxAestheticsScore {
            reasons.append(.unappealing)
        }
        if measurements.isUtility {
            reasons.append(.uninteresting)
        }
        return reasons.sorted()
    }

    // MARK: - Measuring one photo

    private static func measure(_ asset: PHAsset, context: CIContext) async -> Measurements? {
        guard let (image, orientation) = AnalysisImageLoader.image(of: asset, maxSide: analysisImageSide),
            let grey = GreyImage(image),
            let histogram = luminanceHistogram(of: image, context: context)
        else { return nil }

        let edges = grey.edgeMeasurements()
        let aesthetics = try? await CalculateImageAestheticsScoresRequest()
            .perform(on: image, orientation: orientation)

        // Bin i holds the luminances from i / binCount to (i + 1) / binCount: use the middle.
        let binCount = Double(histogram.count)
        let meanLuminance = histogram.enumerated().reduce(0) { sum, bin in
            sum + Double(bin.element) * (Double(bin.offset) + 0.5) / binCount
        }

        return Measurements(
            aestheticsScore: aesthetics?.overallScore,
            isUtility: aesthetics?.isUtility ?? false,
            sharpness: edges.sharpness,
            edgeDirectionality: edges.directionality,
            meanLuminance: meanLuminance,
            darkShare: Double(histogram.prefix(darkBinCount).reduce(0, +)),
            brightShare: Double(histogram.suffix(brightBinCount).reduce(0, +))
        )
    }

    /// Core Image: the share of pixels in each brightness bin (they add up to 1).
    private static func luminanceHistogram(of image: CGImage, context: CIContext) -> [Float]? {
        let input = CIImage(cgImage: image)

        // Grey first, so the histogram is of brightness, not of each colour.
        let grey = CIFilter.colorControls()
        grey.inputImage = input
        grey.saturation = 0

        let histogram = CIFilter.areaHistogram()
        histogram.inputImage = grey.outputImage
        histogram.extent = input.extent
        histogram.count = histogramBinCount
        histogram.scale = 1
        guard let output = histogram.outputImage else { return nil }

        // The result is one row of pixels, one per bin.
        let channelsPerPixel = 4  // red, green, blue, alpha
        let valueCount = histogramBinCount * channelsPerPixel
        var pixels = [Float](repeating: 0, count: valueCount)
        context.render(
            output,
            toBitmap: &pixels,
            rowBytes: valueCount * MemoryLayout<Float>.size,
            bounds: CGRect(x: 0, y: 0, width: histogramBinCount, height: 1),
            format: .RGBAf,
            colorSpace: nil
        )
        // Grey: red = green = blue, so the red channel is enough.
        let bins = stride(from: 0, to: pixels.count, by: channelsPerPixel).map { pixels[$0] }
        let total = bins.reduce(0, +)
        guard total > 0 else { return nil }
        return bins.map { $0 / total }
    }
}
