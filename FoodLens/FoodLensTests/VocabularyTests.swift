import XCTest
@testable import FoodLens

final class VocabularyTests: XCTestCase {

    func testNormalizeFoldsCaseSpacingAndPunctuation() {
        XCTAssertEqual(FoodVocabulary.normalize("  Black_Beans "), "black beans")
        XCTAssertEqual(FoodVocabulary.normalize("Rice!"), "rice")
        XCTAssertEqual(FoodVocabulary.normalize("GARBANZO BEANS"), "chickpea")
        XCTAssertEqual(FoodVocabulary.normalize("scallion"), "green onion")
    }

    func testPluralsOnlyCollapseWhenTheSingularIsKnown() {
        XCTAssertEqual(FoodVocabulary.normalize("carrots"), "carrot")
        XCTAssertEqual(FoodVocabulary.normalize("black beans"), "black beans")
    }

    func testGenericLabelsAreRejected() {
        XCTAssertFalse(FoodVocabulary.isUsableFoodLabel("food"))
        XCTAssertFalse(FoodVocabulary.isUsableFoodLabel("packaged goods"))
        XCTAssertFalse(FoodVocabulary.isUsableFoodLabel("kitchen"))
        XCTAssertTrue(FoodVocabulary.isUsableFoodLabel("bell_pepper"))
        XCTAssertTrue(FoodVocabulary.isUsableFoodLabel("Banana"))
    }

    func testUnknownFoodsFallBackToADefaultPrice() {
        XCTAssertEqual(FoodVocabulary.price(for: "dragonfruit"), FoodVocabulary.defaultUnitPrice)
        XCTAssertEqual(FoodVocabulary.price(for: "Rice"), 1.20, accuracy: 0.001)
    }

    func testIngredientsMergeByName() {
        let list = [
            Ingredient(name: "Rice", source: .photo),
            Ingredient(name: "rice", source: .receipt),
            Ingredient(name: "Onion", source: .manual)
        ]
        XCTAssertEqual(list.mergedByName().count, 2)
    }
}
