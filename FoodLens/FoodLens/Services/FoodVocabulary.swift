import Foundation

/// The app's opinion about what counts as a food word.
///
/// Two jobs. It filters Vision's very general classifier down to things you can
/// eat, and it gives every food a rough shelf price so the on-device planner can
/// add up a plan without a network call. Prices are national ballpark figures
/// for the cheapest common form of the item, and are shown as estimates.
enum FoodVocabulary {

    // MARK: Normalizing

    private static let synonyms: [String: String] = [
        "garbanzo bean": "chickpea",
        "garbanzo": "chickpea",
        "capsicum": "bell pepper",
        "courgette": "zucchini",
        "aubergine": "eggplant",
        "spring onion": "green onion",
        "scallion": "green onion",
        "coriander": "cilantro",
        "maize": "corn",
        "soda pop": "soda",
        "noodle": "pasta",
        "spaghetti": "pasta",
        "macaroni": "pasta",
        "penne": "pasta",
        "ramen noodle": "ramen",
        "peanut butter jar": "peanut butter",
        "ground beef": "ground beef",
        "hamburger meat": "ground beef",
        "sweet potato": "sweet potato",
        "white rice": "rice",
        "brown rice": "rice",
        "jasmine rice": "rice",
        "black bean": "black beans",
        "pinto bean": "pinto beans",
        "kidney bean": "kidney beans",
        "green bean": "green beans"
    ]

    /// Lowercases, trims, drops a trailing plural, and folds known synonyms.
    /// Deliberately simple. It runs on user typed text and on classifier labels.
    static func normalize(_ raw: String) -> String {
        var s = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        s = s.replacingOccurrences(of: "_", with: " ")
        s = s.components(separatedBy: CharacterSet.alphanumerics.union(.whitespaces).inverted).joined()
        s = s.split(separator: " ").joined(separator: " ")
        if let mapped = synonyms[s] { return mapped }
        // Only strip a plural when the singular is a word we know, so "beans"
        // and "greens" survive.
        if s.hasSuffix("es"), knownFoods.contains(String(s.dropLast(2))) {
            return String(s.dropLast(2))
        }
        if s.hasSuffix("s"), knownFoods.contains(String(s.dropLast())) {
            return String(s.dropLast())
        }
        if let mapped = synonyms[s] { return mapped }
        return s
    }

    // MARK: Prices

    /// Rough price for one usable unit: a can, a pound, a dozen, a loaf.
    /// Anything not listed falls back to `defaultUnitPrice`.
    static let unitPrice: [String: Double] = [
        "rice": 1.20,          // per pound from a large bag
        "pasta": 1.10,
        "black beans": 1.00,   // one can
        "pinto beans": 1.00,
        "kidney beans": 1.00,
        "chickpea": 1.10,
        "lentil": 1.40,
        "oats": 0.90,
        "flour": 0.80,
        "tortilla": 2.50,
        "bread": 2.20,
        "egg": 3.60,           // a dozen
        "milk": 3.40,
        "yogurt": 3.80,
        "cheese": 3.50,
        "butter": 4.20,
        "chicken thigh": 2.40,
        "chicken breast": 3.60,
        "ground beef": 5.20,
        "tuna": 1.20,          // one can
        "sardine": 1.60,
        "tofu": 2.20,
        "peanut butter": 3.10,
        "potato": 0.90,
        "sweet potato": 1.30,
        "onion": 1.00,
        "garlic": 0.70,
        "carrot": 1.20,
        "cabbage": 1.40,
        "celery": 1.90,
        "broccoli": 2.10,
        "spinach": 2.60,
        "kale": 2.20,
        "lettuce": 1.90,
        "tomato": 1.90,
        "canned tomato": 1.30,
        "bell pepper": 1.30,
        "zucchini": 1.40,
        "cucumber": 0.90,
        "corn": 0.90,
        "green beans": 1.10,
        "peas": 1.20,
        "mushroom": 2.40,
        "apple": 1.60,
        "banana": 0.70,
        "orange": 1.40,
        "frozen berries": 3.20,
        "salsa": 2.30,
        "soy sauce": 2.60,
        "olive oil": 6.50,
        "vegetable oil": 3.20,
        "salt": 0.60,
        "pepper": 1.60,
        "cumin": 1.80,
        "paprika": 1.80,
        "chili powder": 1.80,
        "curry powder": 2.00,
        "bouillon": 2.10,
        "sugar": 1.10,
        "honey": 4.20,
        "ramen": 0.40
    ]

    static let defaultUnitPrice: Double = 1.75

    static func price(for name: String) -> Double {
        unitPrice[normalize(name)] ?? defaultUnitPrice
    }

    // MARK: Recognition

    /// Every food word the app is willing to put on screen from a classifier.
    /// A short, deliberate list beats a long guessy one: a wrong ingredient
    /// wastes somebody's money.
    static let knownFoods: Set<String> = {
        var set = Set(unitPrice.keys)
        set.formUnion([
            "beans", "greens", "grain", "cereal", "noodle soup", "soup",
            "pumpkin", "squash", "avocado", "lime", "lemon", "grape", "melon",
            "watermelon", "strawberry", "blueberry", "pear", "peach", "plum",
            "mango", "pineapple", "raisin", "date", "almond", "walnut", "cashew",
            "sunflower seed", "sesame", "coconut", "coconut milk", "salmon",
            "shrimp", "pork", "beef", "chicken", "turkey", "ham", "bacon",
            "sausage", "hot dog", "burrito", "taco", "sandwich", "pizza",
            "cracker", "chip", "granola", "juice", "coffee", "tea", "water",
            "broth", "stock", "vinegar", "mayonnaise", "mustard", "ketchup",
            "jam", "syrup", "cornmeal", "grits", "quinoa", "couscous", "barley"
        ])
        return set
    }()

    /// True when a Vision classifier label is a food we are willing to show.
    /// Vision emits identifiers like "bell_pepper" and "food", so the check is
    /// done on the normalized form and drops anything too generic to act on.
    static func isUsableFoodLabel(_ identifier: String) -> Bool {
        let n = normalize(identifier)
        if generic.contains(n) { return false }
        if knownFoods.contains(n) { return true }
        // Compound labels like "canned goods" or "green bell pepper".
        return knownFoods.contains { n.hasSuffix($0) || n.hasPrefix($0) }
    }

    /// Labels that are technically correct and completely useless on a shelf.
    private static let generic: Set<String> = [
        "food", "produce", "vegetable", "fruit", "meal", "dish", "cuisine",
        "ingredient", "plant", "still life", "indoor", "kitchen", "container",
        "packaged goods", "canned goods", "grocery", "meat", "dairy", "snack",
        "drink", "beverage", "table", "plate", "bowl", "bag", "box", "can",
        "jar", "bottle", "label", "text", "person", "hand"
    ]

    /// Staples the on-device planner assumes any kitchen has a little of.
    /// It never bills for these, and the plan says so.
    static let assumedStaples: Set<String> = ["salt", "pepper", "water", "vegetable oil"]
}
