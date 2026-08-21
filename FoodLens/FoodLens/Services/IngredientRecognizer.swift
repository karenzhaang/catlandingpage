import CoreImage
import Foundation
import UIKit
import Vision

/// Turns a photo of a shelf, a counter, or a bag of groceries into a list of
/// ingredient guesses.
///
/// Two Vision requests run over the same image. The classifier recognizes whole
/// foods, and text recognition reads the labels on anything packaged, which is
/// how "black beans" gets found on a can that the classifier only sees as a can.
///
/// The photo never leaves the device. Only the words a person confirms are ever
/// sent anywhere, and only when they ask for a plan.
struct IngredientRecognizer {

    struct Result {
        var ingredients: [Ingredient]
        /// Every label the classifier was confident about, food or not. Used by
        /// the review screen to explain an empty result.
        var rawLabels: [String]
    }

    /// Below this the classifier is guessing, and a wrong ingredient costs money.
    var minimumConfidence: Float = 0.18
    var maximumResults: Int = 12

    func recognize(_ image: UIImage) async throws -> Result {
        guard let cgImage = image.cgImage else { return Result(ingredients: [], rawLabels: []) }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        let classify = VNClassifyImageRequest()
        let readText = VNRecognizeTextRequest()
        readText.recognitionLevel = .accurate
        readText.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        try await Task.detached(priority: .userInitiated) {
            try handler.perform([classify, readText])
        }.value

        let observations = (classify.results ?? [])
            .filter { $0.confidence >= minimumConfidence }
            .sorted { $0.confidence > $1.confidence }

        let rawLabels = observations.prefix(30).map { $0.identifier.replacingOccurrences(of: "_", with: " ") }

        var found: [Ingredient] = observations.compactMap { observation in
            let label = observation.identifier.replacingOccurrences(of: "_", with: " ")
            guard FoodVocabulary.isUsableFoodLabel(label) else { return nil }
            return Ingredient(
                name: label.displayCased(),
                confidence: Double(observation.confidence),
                source: .photo
            )
        }

        found += Self.foodWords(inText: readText.results ?? []).map {
            Ingredient(name: $0.displayCased(), confidence: 0.9, source: .photo)
        }

        return Result(
            ingredients: Array(found.mergedByName().prefix(maximumResults)),
            rawLabels: Array(rawLabels)
        )
    }

    /// Pulls known food words out of packaging text. A label reading
    /// "ORGANIC BLACK BEANS, NO SALT ADDED" should yield "black beans".
    static func foodWords(inText observations: [VNRecognizedTextObservation]) -> [String] {
        let lines = observations.compactMap { $0.topCandidates(1).first?.string.lowercased() }
        var hits: [String] = []
        for line in lines {
            for food in FoodVocabulary.knownFoods where line.contains(food) {
                hits.append(food)
            }
        }
        // Longer matches first, so "black beans" wins over "beans".
        return Array(Set(hits)).sorted { $0.count > $1.count }.reduce(into: [String]()) { out, hit in
            if !out.contains(where: { $0.contains(hit) }) { out.append(hit) }
        }
    }
}

extension String {
    /// "black beans" to "Black beans". Sentence case, not title case, because
    /// title case on a grocery list reads like an advertisement.
    func displayCased() -> String {
        guard let first = first else { return self }
        return String(first).uppercased() + dropFirst()
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
