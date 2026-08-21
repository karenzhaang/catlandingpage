import Foundation

/// One thing to cook. Costs are estimates and are labelled as estimates everywhere
/// they are shown.
struct Meal: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var servings: Int
    var prepMinutes: Int
    /// Names of pantry items this meal leans on. Matched loosely against `Ingredient`.
    var usesFromPantry: [String]
    var shoppingList: [ShoppingItem]
    var steps: [String]
    var estimatedCostPerServing: Double
    /// Plain language, no scolding. See `NutritionCoach`.
    var nutritionNote: String
    var tags: [String]

    /// `id` is deliberately absent: the model does not invent identifiers.
    private enum CodingKeys: String, CodingKey {
        case name, servings, prepMinutes, usesFromPantry, shoppingList, steps
        case estimatedCostPerServing, nutritionNote, tags
    }

    var estimatedTotalCost: Double {
        Money.rounded(estimatedCostPerServing * Double(max(servings, 1)))
    }

    var shoppingCost: Double {
        Money.rounded(shoppingList.reduce(0) { $0 + $1.estimatedCost })
    }

    var needsNothingNew: Bool { shoppingList.isEmpty }
}

struct ShoppingItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var quantity: String
    var estimatedCost: Double
    /// Where it might be cheaper or free. "Most pantries stock this" and so on.
    var note: String

    private enum CodingKeys: String, CodingKey {
        case name, quantity, estimatedCost, note
    }
}

/// A set of meals that fits inside a budget, plus the honest caveats.
struct MealPlan: Identifiable, Codable, Hashable {
    enum Source: String, Codable {
        case claude
        case onDevice

        var label: String {
            switch self {
            case .claude: return "Written for you"
            case .onDevice: return "Built on your phone"
            }
        }
    }

    var id: UUID = UUID()
    var title: String
    var summary: String
    var meals: [Meal]
    var notes: [String]
    /// Things worth asking a nearby resource for, phrased as options not instructions.
    var resourceSuggestions: [String]
    var generatedAt: Date = Date()
    var source: Source = .onDevice

    fileprivate enum CodingKeys: String, CodingKey {
        case title, summary, meals, notes, resourceSuggestions, generatedAt, source
    }

    var estimatedTotalCost: Double {
        Money.rounded(meals.reduce(0) { $0 + $1.shoppingCost })
    }

    var totalServings: Int {
        meals.reduce(0) { $0 + max($1.servings, 1) }
    }

    func remaining(against budget: Budget) -> Double {
        Money.rounded(budget.amount - estimatedTotalCost)
    }
}

/// Everything the planner needs in one value, so the Claude planner and the
/// on-device planner take exactly the same input.
struct PlanRequest: Hashable {
    var pantry: [Ingredient]
    var budget: Budget
    var needs: DietaryNeeds
    /// How many meals to aim for.
    var mealCount: Int = 3
    /// Set when the person has said they are near a pantry or market, so the
    /// plan can mention it. Never sent anywhere unless a plan is requested.
    var nearbyResourceKinds: [FoodResource.Category] = []
}


/// Decoding has two callers with different data. A saved plan carries its own
/// timestamp and origin; a reply from the model carries neither, so both are
/// optional on the way in.
extension MealPlan {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decode(String.self, forKey: .title)
        summary = try container.decode(String.self, forKey: .summary)
        meals = try container.decode([Meal].self, forKey: .meals)
        notes = try container.decodeIfPresent([String].self, forKey: .notes) ?? []
        resourceSuggestions = try container.decodeIfPresent([String].self, forKey: .resourceSuggestions) ?? []
        generatedAt = try container.decodeIfPresent(Date.self, forKey: .generatedAt) ?? Date()
        source = try container.decodeIfPresent(Source.self, forKey: .source) ?? .onDevice
    }
}
