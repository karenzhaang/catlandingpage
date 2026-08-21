import Foundation

/// A small, hand written set of cheap meals used by the on-device planner.
///
/// This exists so the app is useful with no network, no API key, and no account.
/// Somebody standing in a store with two bars of signal still gets a plan.
struct Recipe: Hashable {
    var name: String
    var servings: Int
    var prepMinutes: Int
    /// Normalized names. A recipe is offered when most of these are on hand or cheap.
    var coreIngredients: [String]
    /// Nice but skippable.
    var optionalIngredients: [String]
    var steps: [String]
    var tags: [String]
    /// Requirements, checked against `DietaryNeeds`.
    var containsMeat = false
    var containsPork = false
    var containsDairy = false
    var containsEgg = false
    var containsNuts = false
    var containsGluten = false
    var needsHeat = true

    func excluded(by needs: DietaryNeeds) -> Bool {
        if (needs.vegetarian || needs.vegan) && containsMeat { return true }
        if needs.vegan && (containsDairy || containsEgg) { return true }
        if (needs.noPork || needs.halal || needs.kosher) && containsPork { return true }
        if needs.noDairy && containsDairy { return true }
        if needs.noNuts && containsNuts { return true }
        if needs.noGluten && containsGluten { return true }
        if needsHeat && !(needs.hasStove || needs.hasOven || needs.hasMicrowave) { return true }
        // Anything in the core list that a person cannot eat rules the dish out,
        // whatever the flags above say.
        if coreIngredients.contains(where: { !needs.allows(ingredientNamed: $0) }) { return true }
        return false
    }
}

enum RecipeLibrary {
    static let all: [Recipe] = [
        Recipe(
            name: "Rice and beans with onion",
            servings: 4,
            prepMinutes: 30,
            coreIngredients: ["rice", "black beans", "onion"],
            optionalIngredients: ["garlic", "cumin", "bell pepper", "lime"],
            steps: [
                "Rinse the rice, then cook it with twice its volume of water. Lid on, low heat, about twenty minutes.",
                "While it cooks, chop the onion and soften it in a little oil.",
                "Add the beans with their liquid and any spices you have. Simmer ten minutes.",
                "Spoon the beans over the rice. Salt to taste."
            ],
            tags: ["one pot", "pantry", "makes leftovers"]
        ),
        Recipe(
            name: "Lentil soup",
            servings: 4,
            prepMinutes: 40,
            coreIngredients: ["lentil", "onion", "carrot"],
            optionalIngredients: ["garlic", "celery", "canned tomato", "bouillon", "cumin"],
            steps: [
                "Chop the onion and carrot small. Soften them in oil for five minutes.",
                "Add the lentils and about six cups of water or broth.",
                "Simmer until the lentils fall apart, twenty five to thirty five minutes.",
                "Salt at the end, not the start, so the lentils soften properly."
            ],
            tags: ["one pot", "freezes well", "makes leftovers"]
        ),
        Recipe(
            name: "Egg fried rice",
            servings: 3,
            prepMinutes: 15,
            coreIngredients: ["rice", "egg", "onion"],
            optionalIngredients: ["carrot", "peas", "soy sauce", "green onion", "garlic"],
            steps: [
                "Cold rice from yesterday works best. Fresh rice is fine if you let it cool.",
                "Scramble the eggs in a hot pan, then set them aside.",
                "Fry the onion and any vegetables, add the rice, break up the clumps.",
                "Return the eggs, add soy sauce if you have it."
            ],
            tags: ["fast", "uses leftovers"],
            containsEgg: true
        ),
        Recipe(
            name: "Pasta with tomato and garlic",
            servings: 4,
            prepMinutes: 20,
            coreIngredients: ["pasta", "canned tomato", "garlic"],
            optionalIngredients: ["onion", "olive oil", "cheese", "spinach"],
            steps: [
                "Boil the pasta in well salted water.",
                "Slice the garlic thin and warm it in oil until it smells sweet, not brown.",
                "Add the tomatoes, crush them, simmer while the pasta cooks.",
                "Save a cup of pasta water. Toss everything together, loosen with the water."
            ],
            tags: ["fast", "makes leftovers"],
            containsGluten: true
        ),
        Recipe(
            name: "Bean and cheese tacos",
            servings: 3,
            prepMinutes: 15,
            coreIngredients: ["tortilla", "pinto beans", "cheese"],
            optionalIngredients: ["onion", "salsa", "cabbage", "lime", "cilantro"],
            steps: [
                "Warm the beans in a pan and mash about half of them.",
                "Heat the tortillas one at a time, straight on the burner or in a dry pan.",
                "Fill, add cheese while they are hot, top with anything crunchy."
            ],
            tags: ["fast", "kid friendly"],
            containsDairy: true
        ),
        Recipe(
            name: "Potato and onion hash",
            servings: 3,
            prepMinutes: 30,
            coreIngredients: ["potato", "onion"],
            optionalIngredients: ["egg", "bell pepper", "paprika", "cheese"],
            steps: [
                "Dice the potatoes small so they cook through. Parboil five minutes if you are in a hurry.",
                "Fry them in a single layer, undisturbed, until one side browns.",
                "Add the onion, turn everything, cook until soft.",
                "Top with a fried egg if you have one."
            ],
            tags: ["cheap", "filling"]
        ),
        Recipe(
            name: "Chickpea curry",
            servings: 4,
            prepMinutes: 30,
            coreIngredients: ["chickpea", "onion", "canned tomato"],
            optionalIngredients: ["garlic", "curry powder", "rice", "coconut milk", "spinach"],
            steps: [
                "Soften the onion, then add garlic and spices for thirty seconds.",
                "Add tomatoes and chickpeas, simmer fifteen minutes.",
                "Stir in coconut milk or a splash of water at the end.",
                "Serve over rice, or with bread."
            ],
            tags: ["one pot", "makes leftovers", "freezes well"]
        ),
        Recipe(
            name: "Tuna pasta salad",
            servings: 3,
            prepMinutes: 20,
            coreIngredients: ["pasta", "tuna"],
            optionalIngredients: ["mayonnaise", "onion", "celery", "peas", "lemon"],
            steps: [
                "Cook the pasta, drain it, run cold water over it.",
                "Flake the tuna in, add whatever crunchy vegetable you have.",
                "Dress with mayonnaise or oil and lemon."
            ],
            tags: ["no reheating", "packs for later"],
            containsMeat: true,
            containsGluten: true
        ),
        Recipe(
            name: "Oatmeal, three ways",
            servings: 2,
            prepMinutes: 10,
            coreIngredients: ["oats"],
            optionalIngredients: ["banana", "peanut butter", "milk", "honey", "frozen berries", "raisin"],
            steps: [
                "Half a cup of oats, one cup of water or milk, a pinch of salt.",
                "Simmer five minutes, or microwave two minutes and stir.",
                "Top it: banana and peanut butter, berries and honey, or just butter and salt."
            ],
            tags: ["breakfast", "cheapest", "stretches a long way"]
        ),
        Recipe(
            name: "Cabbage and carrot stir fry",
            servings: 3,
            prepMinutes: 20,
            coreIngredients: ["cabbage", "carrot", "onion"],
            optionalIngredients: ["soy sauce", "garlic", "egg", "rice", "tofu"],
            steps: [
                "Slice everything thin so it cooks fast.",
                "Get the pan hot, oil, then the hardest vegetable first.",
                "Cabbage last, ninety seconds, it should still have some bite.",
                "Soy sauce or salt at the end."
            ],
            tags: ["fast", "stretches a cabbage a long way"]
        ),
        Recipe(
            name: "Bean and corn salad, no cooking",
            servings: 3,
            prepMinutes: 10,
            coreIngredients: ["black beans", "corn", "onion"],
            optionalIngredients: ["lime", "cilantro", "salsa", "bell pepper", "tortilla"],
            steps: [
                "Drain and rinse the beans and the corn.",
                "Chop the onion as small as you can stand to.",
                "Mix, add lime or vinegar, salt.",
                "It is better after an hour, and it keeps three days."
            ],
            tags: ["no cooking", "keeps well", "packs for later"],
            needsHeat: false
        ),
        Recipe(
            name: "Peanut butter overnight oats",
            servings: 1,
            prepMinutes: 5,
            coreIngredients: ["oats", "peanut butter"],
            optionalIngredients: ["milk", "banana", "honey", "raisin"],
            steps: [
                "Half a cup of oats, half a cup of milk or water, a spoon of peanut butter.",
                "Stir, cover, leave it in the fridge overnight.",
                "Eat it cold. No cooking, no dishes beyond the jar."
            ],
            tags: ["no cooking", "breakfast", "make it tonight"],
            containsNuts: true,
            needsHeat: false
        ),
        Recipe(
            name: "Tortilla quesadilla with whatever is left",
            servings: 2,
            prepMinutes: 10,
            coreIngredients: ["tortilla", "cheese"],
            optionalIngredients: ["black beans", "onion", "bell pepper", "spinach", "salsa"],
            steps: [
                "Dry pan, medium heat, tortilla down.",
                "Cheese on half, plus anything small and already cooked.",
                "Fold, press, flip once. Two minutes a side."
            ],
            tags: ["fast", "uses leftovers", "kid friendly"],
            containsDairy: true
        )
    ]
}
