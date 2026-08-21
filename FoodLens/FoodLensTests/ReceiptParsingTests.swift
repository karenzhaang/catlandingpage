import XCTest
@testable import FoodLens

final class ReceiptParsingTests: XCTestCase {

    func testReadsNamesAndPrices() {
        let reading = ReceiptScanner.parse([
            "SAFEWAY #1234",
            "GV BLK BEANS 15OZ    1.09",
            "LONG GRAIN RICE 2LB  $3.49",
            "2 x ONION YELLOW     1.98",
            "SUBTOTAL             6.56",
            "TOTAL                7.12",
            "VISA ****1234"
        ])

        XCTAssertEqual(reading.total ?? 0, 7.12, accuracy: 0.001)
        let foods = reading.foodLines.map(\.name)
        XCTAssertTrue(foods.contains("black beans"), "Got \(foods)")
        XCTAssertTrue(foods.contains("rice"), "Got \(foods)")
        XCTAssertTrue(foods.contains("onion"), "Got \(foods)")
    }

    func testDropsPaymentAndStoreNoise() {
        XCTAssertTrue(ReceiptScanner.isNoise("visa ****1234"))
        XCTAssertTrue(ReceiptScanner.isNoise("thank you for shopping"))
        XCTAssertFalse(ReceiptScanner.isNoise("bananas 1.24"))
    }

    func testTrailingPriceHandlesTaxFlags() {
        XCTAssertEqual(ReceiptScanner.trailingPrice(in: "MILK 1 GAL 3.99 F") ?? 0, 3.99, accuracy: 0.001)
        XCTAssertEqual(ReceiptScanner.trailingPrice(in: "EGGS $4,29") ?? 0, 4.29, accuracy: 0.001)
        XCTAssertNil(ReceiptScanner.trailingPrice(in: "STORE #4471"))
    }

    func testReceiptBecomesIngredients() {
        let reading = ReceiptScanner.parse(["OATS OLD FASHIONED  2.98", "PEANUT BUTTER CRMY  3.12"])
        let names = reading.ingredients.map(\.normalizedName)
        XCTAssertTrue(names.contains("oats"))
        XCTAssertTrue(names.contains("peanut butter"))
        XCTAssertEqual(reading.ingredients.first?.source, .receipt)
    }
}
