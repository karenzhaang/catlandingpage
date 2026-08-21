import Foundation

/// What a plan gives you. Never what it lacks, never a grade, never a warning.
struct NutritionSnapshot: Codable, Hashable {
    struct Element: Identifiable, Codable, Hashable {
        var id: String { name }
        var name: String
        var present: Bool
        /// One sentence on what this does for a body, in ordinary words.
        var plainLanguage: String
    }

    var elements: [Element]
    /// A short paragraph. Descriptive, never prescriptive.
    var summary: String

    var covered: [Element] { elements.filter(\.present) }
    var couldAdd: [Element] { elements.filter { !$0.present } }
}
