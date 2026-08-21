import Foundation

/// What the person has to spend, and who they are feeding.
struct Budget: Codable, Hashable {
    enum Period: String, Codable, CaseIterable, Identifiable {
        case day, week, month
        var id: String { rawValue }

        var label: String {
            switch self {
            case .day: return "a day"
            case .week: return "a week"
            case .month: return "a month"
            }
        }

        var days: Int {
            switch self {
            case .day: return 1
            case .week: return 7
            case .month: return 30
            }
        }
    }

    var amount: Double
    var period: Period
    var householdSize: Int

    static let unset = Budget(amount: 25, period: .week, householdSize: 1)

    /// The number the planner actually reasons about.
    var perPersonPerDay: Double {
        guard householdSize > 0, period.days > 0 else { return 0 }
        return amount / Double(householdSize) / Double(period.days)
    }

    var summary: String {
        "\(Money.string(amount)) for \(period.label), \(householdSize) \(householdSize == 1 ? "person" : "people")"
    }
}

/// Dietary needs are constraints, never preferences to be argued with.
struct DietaryNeeds: Codable, Hashable {
    var vegetarian = false
    var vegan = false
    var halal = false
    var kosher = false
    var noPork = false
    var noDairy = false
    var noNuts = false
    var noGluten = false
    var lowSodium = false
    /// Anything the toggles do not cover.
    var notes: String = ""
    /// A hot plate and a microwave are not a kitchen. The planner needs to know.
    var hasStove = true
    var hasOven = true
    var hasMicrowave = true
    var hasRefrigerator = true

    var activeConstraints: [String] {
        var out: [String] = []
        if vegan { out.append("vegan") } else if vegetarian { out.append("vegetarian") }
        if halal { out.append("halal") }
        if kosher { out.append("kosher") }
        if noPork && !halal && !kosher && !vegetarian && !vegan { out.append("no pork") }
        if noDairy { out.append("no dairy") }
        if noNuts { out.append("no nuts") }
        if noGluten { out.append("no gluten") }
        if lowSodium { out.append("lower sodium") }
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { out.append(trimmed) }
        return out
    }

    /// Name based check, used for the optional extras a recipe suggests and as a
    /// second pass over its core ingredients. The flags on `Recipe` say what a
    /// dish is; this says what a single item is.
    func allows(ingredientNamed name: String) -> Bool {
        let n = FoodVocabulary.normalize(name)
        let meat: Set<String> = ["chicken", "chicken thigh", "chicken breast", "ground beef", "beef", "pork", "ham", "bacon", "sausage", "turkey", "hot dog", "tuna", "sardine", "salmon", "shrimp"]
        let animalProduce: Set<String> = ["egg", "milk", "cheese", "butter", "yogurt", "honey", "mayonnaise"]
        let pork: Set<String> = ["pork", "ham", "bacon", "sausage"]
        let dairy: Set<String> = ["milk", "cheese", "butter", "yogurt"]
        let nuts: Set<String> = ["peanut butter", "almond", "walnut", "cashew"]
        let gluten: Set<String> = ["pasta", "bread", "flour", "couscous", "barley", "ramen", "cracker"]

        if (vegetarian || vegan) && meat.contains(n) { return false }
        if vegan && animalProduce.contains(n) { return false }
        if (noPork || halal || kosher) && pork.contains(n) { return false }
        if noDairy && dairy.contains(n) { return false }
        if noNuts && nuts.contains(n) { return false }
        if noGluten && gluten.contains(n) { return false }
        return true
    }

    var equipment: [String] {
        var out: [String] = []
        if hasStove { out.append("stove") }
        if hasOven { out.append("oven") }
        if hasMicrowave { out.append("microwave") }
        if hasRefrigerator { out.append("refrigerator") }
        if out.isEmpty { out.append("no cooking equipment, food must be ready to eat") }
        return out
    }
}
