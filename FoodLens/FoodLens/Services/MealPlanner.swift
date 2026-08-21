import Foundation

protocol MealPlanning {
    func plan(for request: PlanRequest) async throws -> MealPlan
}

/// Tries Claude, falls back to the on-device planner, and always returns a plan.
///
/// A person who opened this app because money is tight should never get an error
/// screen instead of dinner.
struct MealPlanner: MealPlanning {
    var remote: ClaudeMealPlanner?
    var local: OnDeviceMealPlanner = OnDeviceMealPlanner()
    /// Set when the remote planner failed, so the UI can say why in small text.
    final class Diagnostics: @unchecked Sendable {
        var lastRemoteError: String?
    }
    let diagnostics = Diagnostics()

    func plan(for request: PlanRequest) async throws -> MealPlan {
        if let remote {
            do {
                diagnostics.lastRemoteError = nil
                return try await remote.plan(for: request)
            } catch {
                diagnostics.lastRemoteError = error.localizedDescription
            }
        }
        return try await local.plan(for: request)
    }
}

// MARK: - Claude

struct ClaudeMealPlanner: MealPlanning {
    var client: ClaudeClient

    /// Stable across every request so it can be cached server side. Anything
    /// that changes per person goes in the user message.
    static let systemPrompt = """
    You are the planning engine inside FoodLens, an app used by people who are \
    deciding what to eat with a specific and often small amount of money.

    How to write.
    - Address the person directly and plainly. Short sentences.
    - Never imply that anyone is failing, lazy, or unhealthy. Never moralize \
    about food. There are no good foods and no bad foods here, only food that \
    is available and food that is not.
    - Never suggest that someone should simply buy more, cook more, or plan \
    better. Work with what they told you they have.
    - Do not use exclamation marks or cheerleading. Warm and matter of fact.
    - Do not use em dashes.

    How to plan.
    - Use what is already in their kitchen first. A meal that needs nothing new \
    is worth more than a better meal that needs four purchases.
    - Every shopping item must have a realistic United States shelf price for the \
    cheapest ordinary form of that item, in dollars. Store brand, largest sensible \
    size for one household. Round to the nearest ten cents.
    - The total of every shopping item across the whole plan must come in at or \
    under the stated budget. If it cannot, plan fewer meals rather than going over.
    - Respect dietary needs as hard rules, not preferences. Respect the equipment \
    they listed. If they have no stove, nothing may require one.
    - Steps should be short and assume no special equipment or prior skill.
    - Prefer meals that keep, reheat, or stretch, and say so in the tags.

    Nutrition notes.
    - One or two sentences. Say what the meal gives a body, in ordinary words: \
    protein keeps you full, iron carries oxygen, and so on.
    - Never count calories. Never say a meal is unhealthy, never suggest cutting \
    anything, never mention weight.

    Resource suggestions.
    - Zero to four short lines about what is commonly worth asking for at a food \
    bank, pantry, community fridge, or market near them, given this plan.
    - Phrase these as available options, never as instructions or as charity. \
    Example shape: "Most pantries keep rice and dried beans, which would cover \
    two of these meals."
    - Never mention eligibility, deserving, documentation, or need.
    """

    static var schema: JSONValue {
        let shoppingItem = JSONValue.schemaObject(
            properties: [
                "name": .schemaString,
                "quantity": .schemaString,
                "estimated_cost": .schemaNumber,
                "note": .schemaString
            ],
            required: ["name", "quantity", "estimated_cost", "note"]
        )
        let meal = JSONValue.schemaObject(
            properties: [
                "name": .schemaString,
                "servings": .schemaInteger,
                "prep_minutes": .schemaInteger,
                "uses_from_pantry": .schemaStringArray,
                "shopping_list": .schemaArray(of: shoppingItem),
                "steps": .schemaStringArray,
                "estimated_cost_per_serving": .schemaNumber,
                "nutrition_note": .schemaString,
                "tags": .schemaStringArray
            ],
            required: [
                "name", "servings", "prep_minutes", "uses_from_pantry", "shopping_list",
                "steps", "estimated_cost_per_serving", "nutrition_note", "tags"
            ]
        )
        return .schemaObject(
            properties: [
                "title": .schemaString,
                "summary": .schemaString,
                "meals": .schemaArray(of: meal),
                "notes": .schemaStringArray,
                "resource_suggestions": .schemaStringArray
            ],
            required: ["title", "summary", "meals", "notes", "resource_suggestions"]
        )
    }

    func plan(for request: PlanRequest) async throws -> MealPlan {
        var plan = try await client.structured(
            system: Self.systemPrompt,
            user: Self.userMessage(for: request),
            schema: Self.schema,
            as: MealPlan.self
        )
        plan.source = .claude
        plan.generatedAt = Date()
        return plan
    }

    /// Only words go over the wire. No photos, no location, no identifiers.
    static func userMessage(for request: PlanRequest) -> String {
        var lines: [String] = []

        if request.pantry.isEmpty {
            lines.append("In the kitchen right now: nothing listed.")
        } else {
            let items = request.pantry.map { item -> String in
                if let quantity = item.quantity, !quantity.isEmpty {
                    return "\(item.name) (\(quantity))"
                }
                return item.name
            }
            lines.append("In the kitchen right now: " + items.joined(separator: ", ") + ".")
        }

        lines.append("Money for food: \(Money.string(request.budget.amount)) for \(request.budget.period.label).")
        lines.append("Household: \(request.budget.householdSize) \(request.budget.householdSize == 1 ? "person" : "people").")

        let needs = request.needs.activeConstraints
        lines.append(needs.isEmpty
            ? "Dietary needs: none stated."
            : "Dietary needs, treat as hard rules: " + needs.joined(separator: ", ") + ".")

        lines.append("Available equipment: " + request.needs.equipment.joined(separator: ", ") + ".")

        if !request.nearbyResourceKinds.isEmpty {
            let kinds = request.nearbyResourceKinds.map(\.title).joined(separator: ", ")
            lines.append("Within reach of them: \(kinds). You may reference these in resource_suggestions.")
        }

        lines.append("Plan \(request.mealCount) meals. The shopping list totals across all meals must stay at or under the stated budget.")
        return lines.joined(separator: "\n")
    }
}

// MARK: - On device

/// A scoring pass over `RecipeLibrary`. No network, no key, no account.
struct OnDeviceMealPlanner: MealPlanning {

    func plan(for request: PlanRequest) async throws -> MealPlan {
        let pantry = Set(request.pantry.map(\.normalizedName))
        let candidates = RecipeLibrary.all
            .filter { !$0.excluded(by: request.needs) }
            .map { recipe -> (recipe: Recipe, score: Double, missing: [String]) in
                let missing = recipe.coreIngredients.filter {
                    !pantry.contains($0) && !FoodVocabulary.assumedStaples.contains($0)
                }
                let covered = Double(recipe.coreIngredients.count - missing.count)
                let cost = missing.reduce(0.0) { $0 + FoodVocabulary.price(for: $1) }
                // Reward what is already owned, penalize spend, nudge toward
                // recipes that feed more than one sitting.
                let score = covered * 3.0 - cost * 0.6 + Double(recipe.servings) * 0.2
                return (recipe, score, missing)
            }
            .sorted { $0.score > $1.score }

        var meals: [Meal] = []
        var spent = 0.0
        for candidate in candidates {
            guard meals.count < request.mealCount else { break }
            let cost = candidate.missing.reduce(0.0) { $0 + FoodVocabulary.price(for: $1) }
            // Leave the last dollar alone. Running a budget to exactly zero is
            // not a plan, it is a tightrope.
            guard spent + cost <= max(request.budget.amount - 1, 0) || cost == 0 else { continue }
            spent += cost
            meals.append(meal(from: candidate.recipe, missing: candidate.missing, pantry: pantry, needs: request.needs))
        }

        if meals.isEmpty, let fallback = candidates.first {
            meals.append(meal(from: fallback.recipe, missing: fallback.missing, pantry: pantry, needs: request.needs))
        }

        let usedFromPantry = Set(meals.flatMap(\.usesFromPantry)).count
        var notes: [String] = [
            "Prices here are rough national averages, not your store. Treat them as a starting point.",
            "Salt, pepper, oil and water are assumed and are not costed."
        ]
        if usedFromPantry > 0 {
            notes.insert("This plan leans on \(usedFromPantry) thing\(usedFromPantry == 1 ? "" : "s") you already have.", at: 0)
        }

        return MealPlan(
            title: meals.count == 1 ? "One meal from what you have" : "\(meals.count) meals from what you have",
            summary: summary(meals: meals, spent: spent, budget: request.budget),
            meals: meals,
            notes: notes,
            resourceSuggestions: resourceSuggestions(for: meals),
            generatedAt: Date(),
            source: .onDevice
        )
    }

    private func meal(from recipe: Recipe, missing: [String], pantry: Set<String>, needs: DietaryNeeds) -> Meal {
        let uses = (recipe.coreIngredients + recipe.optionalIngredients)
            .filter { pantry.contains($0) && needs.allows(ingredientNamed: $0) }
        let shopping = missing.map { name in
            ShoppingItem(
                name: name.capitalized(firstOnly: true),
                quantity: "1",
                estimatedCost: Money.rounded(FoodVocabulary.price(for: name)),
                note: OnDeviceMealPlanner.sourcingNote(for: name)
            )
        }
        let total = shopping.reduce(0.0) { $0 + $1.estimatedCost }
        return Meal(
            name: recipe.name,
            servings: recipe.servings,
            prepMinutes: recipe.prepMinutes,
            usesFromPantry: uses,
            shoppingList: shopping,
            steps: recipe.steps,
            estimatedCostPerServing: Money.rounded(total / Double(max(recipe.servings, 1))),
            nutritionNote: NutritionCoach.note(for: recipe),
            tags: recipe.tags
        )
    }

    private func summary(meals: [Meal], spent: Double, budget: Budget) -> String {
        let servings = meals.reduce(0) { $0 + $1.servings }
        if spent == 0 {
            return "\(servings) servings, nothing new to buy."
        }
        let left = Money.rounded(budget.amount - spent)
        var text = "\(servings) servings for \(Money.approximate(spent))."
        if left > 0 {
            text += " That leaves \(Money.string(left)) of \(Money.string(budget.amount))."
        }
        return text
    }

    private func resourceSuggestions(for meals: [Meal]) -> [String] {
        let names = Set(meals.flatMap { $0.shoppingList.map { FoodVocabulary.normalize($0.name) } })
        var out: [String] = []
        let staples = names.intersection(["rice", "pasta", "oats", "black beans", "pinto beans", "lentil", "chickpea", "canned tomato", "tuna"])
        if !staples.isEmpty {
            out.append("Most food banks stock \(staples.sorted().prefix(3).joined(separator: ", ")). Worth a look before the store.")
        }
        if names.contains(where: { ["carrot", "onion", "cabbage", "potato", "spinach", "tomato", "apple", "banana"].contains($0) }) {
            out.append("Many farmers markets match SNAP dollars on produce, often doubling what you spend there.")
        }
        if names.contains("egg") || names.contains("milk") || names.contains("cheese") {
            out.append("Community fridges usually have dairy and eggs, and nobody signs anything.")
        }
        return out
    }

    static func sourcingNote(for normalizedName: String) -> String {
        switch normalizedName {
        case "rice", "pasta", "oats", "flour", "lentil", "black beans", "pinto beans", "kidney beans", "chickpea":
            return "A pantry staple. Food banks nearly always have this."
        case "egg", "milk", "cheese", "butter", "yogurt":
            return "Check a community fridge first if there is one near you."
        case "carrot", "onion", "potato", "cabbage", "spinach", "tomato", "apple", "banana":
            return "Cheapest loose, and markets often match SNAP on produce."
        case "canned tomato", "tuna", "sardine", "peanut butter":
            return "Shelf stable, so buying two when it is cheap is not waste."
        default:
            return "Store brand is the same food."
        }
    }
}

private extension String {
    func capitalized(firstOnly: Bool) -> String {
        guard firstOnly, let first = first else { return self }
        return String(first).uppercased() + dropFirst()
    }
}
