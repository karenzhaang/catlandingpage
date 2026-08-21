import XCTest
@testable import FoodLens

/// The whole point of the app is the way it talks. These tests fail the build
/// when the copy drifts back toward grading people.
final class ToneTests: XCTestCase {

    func testTheCheckerCatchesShamingLanguage() {
        XCTAssertFalse(NonJudgmentalLanguage.isClean("This meal is unhealthy."))
        XCTAssertFalse(NonJudgmentalLanguage.isClean("You should really cut back on rice."))
        XCTAssertFalse(NonJudgmentalLanguage.isClean("Handouts for the needy."))
        XCTAssertTrue(NonJudgmentalLanguage.isClean("Beans give you protein and fiber."))
    }

    func testEveryRecipeReadsCleanly() {
        for recipe in RecipeLibrary.all {
            let text = ([recipe.name] + recipe.steps + recipe.tags).joined(separator: " ")
            XCTAssertTrue(
                NonJudgmentalLanguage.isClean(text),
                "\(recipe.name) contains \(NonJudgmentalLanguage.violations(in: text))"
            )
        }
    }

    func testNutritionNotesNeverGradeTheFood() {
        for recipe in RecipeLibrary.all {
            let note = NutritionCoach.note(for: recipe)
            XCTAssertTrue(
                NonJudgmentalLanguage.isClean(note),
                "\(recipe.name): \(NonJudgmentalLanguage.violations(in: note))"
            )
            XCTAssertFalse(note.lowercased().contains("calorie"), "Calories are not counted here")
        }
    }

    func testResourceCopyDoesNotTalkAboutDeservingOrEligibility() {
        for category in FoodResource.Category.allCases {
            let text = category.title + " " + category.whatToExpect
            XCTAssertTrue(
                NonJudgmentalLanguage.isClean(text),
                "\(category.rawValue): \(NonJudgmentalLanguage.violations(in: text))"
            )
        }
    }

    func testSystemPromptStatesTheRules() {
        // The prompt is the one place the banned words appear, because it is
        // where they are banned.
        let prompt = ClaudeMealPlanner.systemPrompt
        XCTAssertTrue(prompt.contains("Never say a meal is unhealthy"))
        XCTAssertTrue(prompt.contains("Never count calories"))
        XCTAssertTrue(prompt.contains("hard rules"))
        XCTAssertFalse(prompt.contains("—"), "House style: no em dashes")
    }

    func testSourcingNotesStayNeutral() {
        for name in ["rice", "egg", "carrot", "tuna", "dragonfruit"] {
            let note = OnDeviceMealPlanner.sourcingNote(for: name)
            XCTAssertTrue(NonJudgmentalLanguage.isClean(note), "\(name): \(note)")
        }
    }
}
