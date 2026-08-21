import Foundation

/// Nutrition explained without judgment.
///
/// The rule this file exists to enforce: describe what food gives a body, never
/// grade the food or the person eating it. No calories, no weight, no "healthy"
/// and "unhealthy", no advice to cut anything out.
enum NutritionCoach {

    /// Ordinary words for what a food does. Keys are normalized names.
    private static let contributions: [String: (element: String, plain: String)] = [
        "black beans": ("protein and fiber", "Beans give you protein and fiber, which is what keeps a meal from wearing off in an hour."),
        "pinto beans": ("protein and fiber", "Beans give you protein and fiber, which is what keeps a meal from wearing off in an hour."),
        "kidney beans": ("protein and fiber", "Beans give you protein and fiber, which is what keeps a meal from wearing off in an hour."),
        "chickpea": ("protein and fiber", "Chickpeas carry protein and fiber, and they hold up in the fridge for days."),
        "lentil": ("protein and iron", "Lentils bring protein and iron. Iron is what moves oxygen around your body, which is most of what tiredness is about."),
        "egg": ("protein", "Eggs are close to complete protein for very little money."),
        "tuna": ("protein", "Canned fish is protein plus the fats your brain runs on."),
        "sardine": ("protein and calcium", "Sardines have protein, calcium, and the fats your brain runs on."),
        "chicken thigh": ("protein", "Chicken is straightforward protein, and thighs cost less than breasts and stay juicier."),
        "chicken breast": ("protein", "Chicken is straightforward protein."),
        "ground beef": ("protein and iron", "Beef brings protein and iron together."),
        "tofu": ("protein", "Tofu is protein that takes on whatever flavor you cook it with."),
        "peanut butter": ("protein and fats", "Peanut butter is protein and fat, which is why a spoonful holds you for a while."),
        "milk": ("calcium and protein", "Milk carries calcium and protein, which bones and muscles both use."),
        "yogurt": ("calcium and protein", "Yogurt has calcium, protein, and bacteria your gut gets along with."),
        "cheese": ("calcium and protein", "Cheese adds calcium, protein, and salt, which makes plain food taste like something."),
        "rice": ("energy", "Rice is steady energy, and it stretches everything else on the plate."),
        "pasta": ("energy", "Pasta is quick energy and it feeds several people from one pot."),
        "oats": ("energy and fiber", "Oats are slow energy and fiber, which is why they hold until lunch."),
        "potato": ("energy, potassium and vitamin C", "Potatoes are more than starch. They carry potassium and vitamin C too."),
        "sweet potato": ("vitamin A", "Sweet potatoes are full of vitamin A, which your eyes and skin use."),
        "bread": ("energy", "Bread is energy, and it makes anything into a meal you can carry."),
        "tortilla": ("energy", "Tortillas turn leftovers into a meal you can eat with one hand."),
        "carrot": ("vitamin A", "Carrots carry vitamin A. They also keep for weeks, which matters."),
        "spinach": ("iron and folate", "Spinach brings iron and folate, and it cooks down to nothing so it is easy to add."),
        "kale": ("vitamin K and C", "Kale keeps longer than most greens and holds its vitamins after cooking."),
        "cabbage": ("vitamin C and fiber", "Cabbage is vitamin C and fiber, and half a head goes a long way."),
        "broccoli": ("vitamin C and fiber", "Broccoli gives vitamin C and fiber, frozen just as well as fresh."),
        "tomato": ("vitamin C", "Tomatoes bring vitamin C and the acid that makes a pot of beans taste finished."),
        "canned tomato": ("vitamin C", "Canned tomatoes are picked ripe, so they are not a lesser version of fresh."),
        "onion": ("flavor and vitamin C", "Onions are how cheap food starts tasting like cooking."),
        "garlic": ("flavor", "Garlic costs almost nothing and changes everything it touches."),
        "bell pepper": ("vitamin C", "Peppers are one of the highest vitamin C foods in the store."),
        "banana": ("potassium and energy", "Bananas are potassium and quick energy, and they need no preparation at all."),
        "apple": ("fiber and vitamin C", "Apples keep for weeks in a fridge and travel without bruising much."),
        "orange": ("vitamin C", "Citrus is vitamin C, and the peel keeps it fresh with no packaging."),
        "frozen berries": ("vitamin C", "Frozen fruit is frozen at picking, so it is not a step down from fresh."),
        "peas": ("protein and fiber", "Frozen peas are protein and fiber, and they cost the same in every season."),
        "corn": ("energy and fiber", "Corn is energy and fiber, and frozen or canned it keeps all year.")
    ]

    /// One or two sentences for a recipe. Assembled from what it actually contains.
    static func note(for recipe: Recipe) -> String {
        let names = recipe.coreIngredients + recipe.optionalIngredients
        let found = names.compactMap { contributions[FoodVocabulary.normalize($0)] }
        guard let first = found.first else {
            return "A hot meal is worth something on its own."
        }
        if found.count > 1, let second = found.dropFirst().first(where: { $0.element != first.element }) {
            return first.plain + " " + second.plain
        }
        return first.plain
    }

    /// What a whole plan puts on the table, written as presence rather than absence.
    static func snapshot(for plan: MealPlan) -> NutritionSnapshot {
        let all = Set(
            plan.meals.flatMap { meal in
                (meal.usesFromPantry + meal.shoppingList.map(\.name)).map(FoodVocabulary.normalize)
            }
        )

        func has(_ group: Set<String>) -> Bool { !all.intersection(group).isEmpty }

        let elements: [NutritionSnapshot.Element] = [
            .init(
                name: "Protein",
                present: has(["black beans", "pinto beans", "kidney beans", "chickpea", "lentil", "egg", "tuna", "sardine", "chicken thigh", "chicken breast", "ground beef", "tofu", "peanut butter", "milk", "yogurt", "cheese", "peas"]),
                plainLanguage: "Keeps a meal with you for hours instead of minutes."
            ),
            .init(
                name: "Vegetables",
                present: has(["carrot", "onion", "cabbage", "spinach", "kale", "broccoli", "tomato", "canned tomato", "bell pepper", "zucchini", "celery", "mushroom", "green beans", "peas", "corn", "lettuce", "cucumber"]),
                plainLanguage: "Vitamins your body cannot make on its own, plus fiber."
            ),
            .init(
                name: "Fruit",
                present: has(["apple", "banana", "orange", "frozen berries", "raisin", "lemon", "lime", "mango", "pear", "peach"]),
                plainLanguage: "Vitamin C, and something sweet that is not a purchase you regret."
            ),
            .init(
                name: "Grains",
                present: has(["rice", "pasta", "oats", "bread", "tortilla", "flour", "quinoa", "couscous", "barley", "cornmeal", "grits"]),
                plainLanguage: "The energy the rest of the plate is built on."
            ),
            .init(
                name: "Calcium",
                present: has(["milk", "yogurt", "cheese", "sardine", "kale", "tofu"]),
                plainLanguage: "Bones and teeth use it, and so do muscles when they contract."
            ),
            .init(
                name: "Iron",
                present: has(["lentil", "spinach", "ground beef", "black beans", "kidney beans", "tofu", "chickpea"]),
                plainLanguage: "Carries oxygen around your body. Low iron feels like being tired for no reason."
            )
        ]

        let covered = elements.filter(\.present).map(\.name)
        let summary: String
        switch covered.count {
        case 0:
            summary = "This plan is mostly energy. That is still food, and food on a hard week counts."
        case elements.count:
            summary = "This plan covers every group the app looks at. Nothing here needs adding."
        default:
            let list = covered.joined(separator: ", ").lowercased()
            summary = "This plan brings \(list). Anything else is optional, not missing."
        }

        return NutritionSnapshot(elements: elements, summary: summary)
    }
}

/// A guard against the app drifting into the tone it was built to avoid.
///
/// Used by the tests over every string the app ships, and available at runtime
/// for text that arrives from the model.
enum NonJudgmentalLanguage {
    /// Words and phrases that shame, grade, or prescribe.
    static let disallowed: [String] = [
        "unhealthy", "junk food", "bad for you", "empty calories", "guilt",
        "guilty", "cheat meal", "cheat day", "indulgent", "clean eating",
        "you should really", "you need to stop", "cut back on", "cut out",
        "lose weight", "weight loss", "diet plan", "burn off", "deserve",
        "undeserving", "handout", "handouts", "the needy", "less fortunate",
        "poor people", "just budget better", "learn to cook"
    ]

    /// Returns every disallowed phrase found in the text, lowercased.
    static func violations(in text: String) -> [String] {
        let haystack = text.lowercased()
        return disallowed.filter { haystack.contains($0) }
    }

    static func isClean(_ text: String) -> Bool { violations(in: text).isEmpty }
}
