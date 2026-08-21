import Foundation

/// Something the person already has. Detected from a photo, read off a receipt,
/// or typed in by hand. Everything here is editable by the person, because the
/// recognizer is a suggestion and they are the authority on their own kitchen.
struct Ingredient: Identifiable, Hashable, Codable {
    enum Source: String, Codable, Hashable {
        case photo
        case receipt
        case manual

        var label: String {
            switch self {
            case .photo: return "from a photo"
            case .receipt: return "from a receipt"
            case .manual: return "added by you"
            }
        }
    }

    var id: UUID = UUID()
    var name: String
    /// Free text, because "half a bag" is a real quantity.
    var quantity: String?
    /// Vision confidence, 0 to 1. Nil when a person typed it in.
    var confidence: Double?
    var source: Source

    init(id: UUID = UUID(), name: String, quantity: String? = nil, confidence: Double? = nil, source: Source = .manual) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.confidence = confidence
        self.source = source
    }

    /// Lowercased, trimmed, singular-ish. Used for matching against recipes.
    var normalizedName: String { FoodVocabulary.normalize(name) }

    var isLowConfidence: Bool {
        guard let confidence else { return false }
        return confidence < 0.5
    }
}

extension Array where Element == Ingredient {
    /// Keeps the first occurrence of each normalized name and drops repeats,
    /// so a photo and a receipt of the same beans do not stack up.
    func mergedByName() -> [Ingredient] {
        var seen = Set<String>()
        var out: [Ingredient] = []
        for item in self {
            let key = item.normalizedName
            guard !key.isEmpty, !seen.contains(key) else { continue }
            seen.insert(key)
            out.append(item)
        }
        return out
    }
}
