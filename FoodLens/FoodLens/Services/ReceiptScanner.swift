import Foundation
import UIKit
import Vision

/// Reads a grocery receipt or a shelf tag with on-device OCR.
///
/// Receipts are the fastest way to tell the app what is in a kitchen, and they
/// carry the one number the planner cannot guess: what things actually cost at
/// the store this person shops at.
struct ReceiptScanner {

    struct Line: Identifiable, Hashable {
        var id = UUID()
        var rawText: String
        var name: String
        var price: Double?
        /// True when the name matched something in the food vocabulary.
        var looksLikeFood: Bool
    }

    struct Reading {
        var lines: [Line]
        var total: Double?
        var storeName: String?

        var foodLines: [Line] { lines.filter(\.looksLikeFood) }

        var ingredients: [Ingredient] {
            foodLines.map { Ingredient(name: $0.name.displayCased(), confidence: 0.85, source: .receipt) }
                .mergedByName()
        }
    }

    func scan(_ image: UIImage) async throws -> Reading {
        guard let cgImage = image.cgImage else { return Reading(lines: [], total: nil, storeName: nil) }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false // receipts are not prose
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation), options: [:])
        try await Task.detached(priority: .userInitiated) {
            try handler.perform([request])
        }.value

        let strings = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return Self.parse(strings)
    }

    // MARK: Parsing

    /// Receipt layouts vary wildly, so this stays deliberately forgiving: find a
    /// trailing price, treat what precedes it as a name, and let the person fix
    /// anything it got wrong.
    static func parse(_ strings: [String]) -> Reading {
        var lines: [Line] = []
        var total: Double?

        for raw in strings {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }

            let price = trailingPrice(in: text)
            let lowered = text.lowercased()

            if lowered.contains("total"), !lowered.contains("subtotal"), let price {
                total = price
                continue
            }
            if isNoise(lowered) { continue }

            let name = cleanedName(from: text)
            guard !name.isEmpty else { continue }
            let normalized = FoodVocabulary.normalize(name)
            let isFood = FoodVocabulary.knownFoods.contains(normalized)
                || FoodVocabulary.knownFoods.contains(where: { normalized.contains($0) })

            lines.append(Line(rawText: text, name: isFood ? bestFoodMatch(in: normalized) : name, price: price, looksLikeFood: isFood))
        }

        return Reading(lines: lines, total: total, storeName: strings.first)
    }

    /// "$4.29", "4.29", "4.29 F" at the end of a line.
    static func trailingPrice(in text: String) -> Double? {
        let pattern = #"\$?\s*(\d{1,4}[.,]\d{2})\s*[A-Za-z]?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return Double(text[range].replacingOccurrences(of: ",", with: "."))
    }

    /// Strips prices, item codes, quantity prefixes and trailing tax flags.
    static func cleanedName(from text: String) -> String {
        var s = text
        if let regex = try? NSRegularExpression(pattern: #"\$?\s*\d{1,4}[.,]\d{2}\s*[A-Za-z]?$"#) {
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        if let regex = try? NSRegularExpression(pattern: #"^\s*\d{4,}\s*"#) { // UPC style codes
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        if let regex = try? NSRegularExpression(pattern: #"^\s*\d+\s*[xX@]\s*"#) { // "2 x"
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        return s.trimmingCharacters(in: CharacterSet(charactersIn: " .-*#"))
    }

    /// Receipt names are abbreviated, so match the longest known food contained
    /// in the line: "GV BLK BEANS 15OZ" is not going to match exactly.
    static func bestFoodMatch(in normalized: String) -> String {
        let matches = FoodVocabulary.knownFoods.filter { normalized.contains($0) }
        return matches.max(by: { $0.count < $1.count }) ?? normalized
    }

    private static let noiseMarkers = [
        "subtotal", "tax", "change", "cash", "credit", "debit", "visa", "mastercard",
        "balance", "thank you", "customer copy", "auth", "ref #", "terminal",
        "cashier", "store #", "survey", "www.", "http", "member", "savings",
        "ebt", "snap balance"
    ]

    static func isNoise(_ lowercased: String) -> Bool {
        noiseMarkers.contains { lowercased.contains($0) }
    }
}
