import XCTest
@testable import FoodLens

final class NutritionTests: XCTestCase {

    private func plan(with names: [String]) -> MealPlan {
        MealPlan(
            title: "t",
            summary: "s",
            meals: [
                Meal(
                    name: "m",
                    servings: 2,
                    prepMinutes: 10,
                    usesFromPantry: names,
                    shoppingList: [],
                    steps: [],
                    estimatedCostPerServing: 0,
                    nutritionNote: "",
                    tags: []
                )
            ],
            notes: [],
            resourceSuggestions: []
        )
    }

    func testSnapshotReportsWhatIsPresent() {
        let snapshot = NutritionCoach.snapshot(for: plan(with: ["lentil", "carrot", "rice"]))
        let covered = Set(snapshot.covered.map(\.name))
        XCTAssertTrue(covered.contains("Protein"))
        XCTAssertTrue(covered.contains("Vegetables"))
        XCTAssertTrue(covered.contains("Grains"))
        XCTAssertTrue(covered.contains("Iron"))
    }

    func testAThinPlanIsDescribedWithoutBlame() {
        let snapshot = NutritionCoach.snapshot(for: plan(with: ["ramen"]))
        XCTAssertTrue(NonJudgmentalLanguage.isClean(snapshot.summary), snapshot.summary)
        XCTAssertTrue(snapshot.covered.isEmpty)
        XCTAssertTrue(snapshot.summary.contains("still food"), snapshot.summary)
        for element in snapshot.elements {
            XCTAssertTrue(NonJudgmentalLanguage.isClean(element.plainLanguage))
        }
    }

    func testMissingGroupsAreOptionalNotMissing() {
        let snapshot = NutritionCoach.snapshot(for: plan(with: ["rice"]))
        XCTAssertFalse(snapshot.couldAdd.isEmpty)
        XCTAssertTrue(snapshot.summary.contains("optional") || snapshot.summary.contains("still food"))
    }
}
