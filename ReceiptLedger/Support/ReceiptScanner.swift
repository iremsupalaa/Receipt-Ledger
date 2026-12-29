import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Reads a photo of a receipt. Everything happens on the device; the photo is never sent anywhere.
enum ReceiptScanner {
    /// Reads an image file, turning it upright first if the camera was held sideways.
    static func scan(_ photo: Data) async throws -> ParsedReceipt {
        guard let source = CGImageSourceCreateWithData(photo as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { throw CocoaError(.fileReadCorruptFile) }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let orientation = (properties?[kCGImagePropertyOrientation] as? UInt32)
            .flatMap(CGImagePropertyOrientation.init) ?? .up
        return try await scan(image, orientation: orientation)
    }

    static func scan(_ image: CGImage, orientation: CGImagePropertyOrientation = .up) async throws -> ParsedReceipt {
        let pieces = try await recognizeText(in: image, orientation: orientation)
        return ReceiptParser.parse(TextLineMerger.lines(from: pieces))
    }

    /// Runs in the background, because recognition can take a second or more and would freeze the screen.
    @concurrent
    nonisolated private static func recognizeText(
        in image: CGImage,
        orientation: CGImagePropertyOrientation
    ) async throws -> [RecognizedText] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Language correction "fixes" shop names and amounts into dictionary words.
        request.usesLanguageCorrection = false
        // Older iOS versions can't recognize Turkish. Their default still reads the digits and plain letters.
        if try request.supportedRecognitionLanguages().contains("tr-TR") {
            request.recognitionLanguages = ["tr-TR"]
        }

        try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])

        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            // Vision measures from the bottom left, RecognizedText from the top left.
            let box = observation.boundingBox
            return RecognizedText(
                text: text,
                box: CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
            )
        }
    }
}
