import XCTest
@testable import FoodLens

final class ClaudeRequestTests: XCTestCase {

    private func encoded(_ value: JSONValue) throws -> [String: Any] {
        let data = try JSONEncoder().encode(value)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    func testSchemaMeetsStructuredOutputRules() throws {
        let object = try encoded(ClaudeMealPlanner.schema)

        XCTAssertEqual(object["type"] as? String, "object")
        XCTAssertEqual(object["additionalProperties"] as? Bool, false)
        let required = try XCTUnwrap(object["required"] as? [String])
        XCTAssertEqual(Set(required), ["title", "summary", "meals", "notes", "resource_suggestions"])

        // Structured outputs reject an object without additionalProperties: false,
        // at any depth, so walk the whole tree.
        func check(_ node: Any) {
            guard let dictionary = node as? [String: Any] else { return }
            if dictionary["type"] as? String == "object" {
                XCTAssertEqual(dictionary["additionalProperties"] as? Bool, false)
                XCTAssertNotNil(dictionary["required"])
            }
            for value in dictionary.values {
                check(value)
                if let list = value as? [Any] { list.forEach(check) }
            }
        }
        check(object)
    }

    func testUserMessageCarriesEverythingThePlannerNeeds() {
        var needs = DietaryNeeds()
        needs.halal = true
        needs.hasOven = false

        let message = ClaudeMealPlanner.userMessage(
            for: PlanRequest(
                pantry: [Ingredient(name: "Rice", quantity: "half a bag", source: .manual)],
                budget: Budget(amount: 32.50, period: .week, householdSize: 3),
                needs: needs,
                mealCount: 4,
                nearbyResourceKinds: [.foodBank]
            )
        )

        XCTAssertTrue(message.contains("Rice (half a bag)"))
        XCTAssertTrue(message.contains("32.50"))
        XCTAssertTrue(message.contains("3 people"))
        XCTAssertTrue(message.contains("halal"))
        XCTAssertTrue(message.contains("Plan 4 meals"))
        XCTAssertTrue(message.contains("Food bank"))
        XCTAssertFalse(message.contains("oven"), "Equipment they do not have should not be offered")
    }

    func testEmptyKitchenIsStatedPlainly() {
        let message = ClaudeMealPlanner.userMessage(
            for: PlanRequest(pantry: [], budget: .unset, needs: DietaryNeeds())
        )
        XCTAssertTrue(message.contains("nothing listed"))
    }

    func testAModelShapedResponseDecodes() throws {
        let json = """
        {
          "title": "Three meals for the week",
          "summary": "Two of these need nothing new.",
          "meals": [
            {
              "name": "Rice and beans",
              "servings": 4,
              "prep_minutes": 30,
              "uses_from_pantry": ["rice", "black beans"],
              "shopping_list": [
                {"name": "Onion", "quantity": "1", "estimated_cost": 1.0, "note": "Cheapest loose."}
              ],
              "steps": ["Cook the rice.", "Warm the beans."],
              "estimated_cost_per_serving": 0.25,
              "nutrition_note": "Protein and fiber, which is what holds a meal together.",
              "tags": ["one pot"]
            }
          ],
          "notes": ["Prices are estimates."],
          "resource_suggestions": ["Most pantries keep rice."]
        }
        """
        let plan = try ClaudeClient.snakeCaseDecoder.decode(MealPlan.self, from: Data(json.utf8))

        XCTAssertEqual(plan.meals.count, 1)
        let meal = try XCTUnwrap(plan.meals.first)
        XCTAssertEqual(meal.prepMinutes, 30)
        XCTAssertEqual(meal.usesFromPantry, ["rice", "black beans"])
        XCTAssertEqual(meal.shoppingList.first?.estimatedCost ?? 0, 1.0, accuracy: 0.001)
        XCTAssertEqual(plan.estimatedTotalCost, 1.0, accuracy: 0.001)
        XCTAssertEqual(plan.source, .onDevice, "Source is set by the planner, not the model")
    }

    func testRelayConfigurationSendsNoKey() {
        let config = ClaudeClient.Configuration.relay(URL(string: "https://relay.example/plan")!)
        XCTAssertNil(config.apiKey, "The key belongs on the relay, never in the app")
        XCTAssertEqual(config.model, "claude-opus-5")
    }
}
