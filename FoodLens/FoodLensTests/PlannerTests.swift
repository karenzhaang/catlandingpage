import XCTest
@testable import FoodLens

final class PlannerTests: XCTestCase {

    private func pantry(_ names: [String]) -> [Ingredient] {
        names.map { Ingredient(name: $0, source: .manual) }
    }

    func testPlanUsesWhatIsAlreadyThere() async throws {
        let request = PlanRequest(
            pantry: pantry(["rice", "black beans", "onion"]),
            budget: Budget(amount: 20, period: .week, householdSize: 1),
            needs: DietaryNeeds()
        )
        let plan = try await OnDeviceMealPlanner().plan(for: request)

        XCTAssertFalse(plan.meals.isEmpty)
        let first = try XCTUnwrap(plan.meals.first)
        XCTAssertFalse(first.usesFromPantry.isEmpty, "The top meal should lean on the pantry")
        XCTAssertTrue(first.shoppingList.isEmpty, "Rice, beans and onion need nothing bought")
        XCTAssertEqual(first.estimatedCostPerServing, 0)
    }

    func testPlanStaysUnderBudget() async throws {
        let request = PlanRequest(
            pantry: [],
            budget: Budget(amount: 8, period: .week, householdSize: 1),
            needs: DietaryNeeds(),
            mealCount: 3
        )
        let plan = try await OnDeviceMealPlanner().plan(for: request)
        XCTAssertLessThanOrEqual(plan.estimatedTotalCost, 8.0)
    }

    func testDietaryNeedsAreHardRules() async throws {
        var needs = DietaryNeeds()
        needs.vegan = true
        needs.noNuts = true

        let request = PlanRequest(
            pantry: pantry(["pasta", "tuna", "cheese", "oats", "peanut butter"]),
            budget: Budget(amount: 30, period: .week, householdSize: 2),
            needs: needs,
            mealCount: 4
        )
        let plan = try await OnDeviceMealPlanner().plan(for: request)

        let names = plan.meals.map(\.name)
        XCTAssertFalse(names.contains("Tuna pasta salad"), "Vegan rules out fish")
        XCTAssertFalse(names.contains("Bean and cheese tacos"), "Vegan rules out dairy")
        XCTAssertFalse(names.contains("Peanut butter overnight oats"), "No nuts rules out peanut butter")
    }

    func testNoCookingEquipmentGivesFoodThatNeedsNoHeat() async throws {
        var needs = DietaryNeeds()
        needs.hasStove = false
        needs.hasOven = false
        needs.hasMicrowave = false

        let request = PlanRequest(
            pantry: pantry(["oats", "peanut butter", "banana"]),
            budget: Budget(amount: 15, period: .week, householdSize: 1),
            needs: needs
        )
        let plan = try await OnDeviceMealPlanner().plan(for: request)

        XCTAssertFalse(plan.meals.isEmpty)
        for meal in plan.meals {
            let recipe = RecipeLibrary.all.first { $0.name == meal.name }
            XCTAssertEqual(recipe?.needsHeat, false, "\(meal.name) needs heat but there is nothing to heat it with")
        }
    }

    func testAlwaysReturnsSomethingEvenWithNothingAndNoMoney() async throws {
        let request = PlanRequest(
            pantry: [],
            budget: Budget(amount: 0, period: .day, householdSize: 1),
            needs: DietaryNeeds()
        )
        let plan = try await OnDeviceMealPlanner().plan(for: request)
        XCTAssertFalse(plan.meals.isEmpty, "An empty kitchen and no money is exactly when this app has to answer")
    }

    func testFallsBackToOnDeviceWhenTheServiceFails() async throws {
        var planner = MealPlanner()
        planner.remote = ClaudeMealPlanner(
            client: ClaudeClient(configuration: .relay(URL(string: "https://127.0.0.1:1/plan")!))
        )
        let plan = try await planner.plan(
            for: PlanRequest(
                pantry: pantry(["rice", "black beans", "onion"]),
                budget: Budget(amount: 20, period: .week, householdSize: 1),
                needs: DietaryNeeds()
            )
        )
        XCTAssertEqual(plan.source, .onDevice)
        XCTAssertNotNil(planner.diagnostics.lastRemoteError)
    }
}
