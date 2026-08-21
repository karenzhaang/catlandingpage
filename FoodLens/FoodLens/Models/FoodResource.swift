import CoreLocation
import Foundation
import MapKit

/// A place that has food, sorted by how it is usually accessed rather than by
/// who runs it.
struct FoodResource: Identifiable, Hashable {
    enum Category: String, CaseIterable, Identifiable, Codable {
        case foodBank
        case pantry
        case communityFridge
        case freeMeal
        case farmersMarket
        case groceryEBT
        case wic
        case schoolMeals

        var id: String { rawValue }

        var title: String {
            switch self {
            case .foodBank: return "Food bank"
            case .pantry: return "Food pantry"
            case .communityFridge: return "Community fridge"
            case .freeMeal: return "Free meal"
            case .farmersMarket: return "Farmers market"
            case .groceryEBT: return "Grocery, takes EBT"
            case .wic: return "WIC office"
            case .schoolMeals: return "School meals"
            }
        }

        var symbol: String {
            switch self {
            case .foodBank: return "shippingbox"
            case .pantry: return "basket"
            case .communityFridge: return "refrigerator"
            case .freeMeal: return "fork.knife"
            case .farmersMarket: return "carrot"
            case .groceryEBT: return "cart"
            case .wic: return "heart.text.square"
            case .schoolMeals: return "backpack"
            }
        }

        /// What usually happens when you walk in. Written so nobody has to ask
        /// a stranger a question they would rather not ask.
        var whatToExpect: String {
            switch self {
            case .foodBank:
                return "Usually a line, then a box or a cart of groceries. Most do not ask for documents. Bring a bag if you have one."
            case .pantry:
                return "Often shelves you walk through and pick from. Hours are usually short, so calling first saves a trip."
            case .communityFridge:
                return "Open to anyone, any time. Take what you need. No sign in, nobody asks anything."
            case .freeMeal:
                return "A hot meal served at a set time. You sit and eat. No cost, no questions."
            case .farmersMarket:
                return "Many markets match SNAP dollars, so ten can buy twenty of produce. Ask at the information tent."
            case .groceryEBT:
                return "A regular store that accepts EBT at the register, same as any card."
            case .wic:
                return "Support for pregnant people, new parents, and kids under five. Benefits load on a card."
            case .schoolMeals:
                return "Breakfast and lunch during the school year, and often free meals over the summer for anyone under eighteen."
            }
        }

        /// The queries MapKit actually understands for this category.
        var searchTerms: [String] {
            switch self {
            case .foodBank: return ["food bank"]
            case .pantry: return ["food pantry", "food assistance"]
            case .communityFridge: return ["community fridge", "free fridge"]
            case .freeMeal: return ["soup kitchen", "free meals", "community meal"]
            case .farmersMarket: return ["farmers market"]
            case .groceryEBT: return ["grocery store", "supermarket"]
            case .wic: return ["WIC office"]
            case .schoolMeals: return ["public school"]
            }
        }
    }

    var id: String
    var name: String
    var category: Category
    var coordinate: CLLocationCoordinate2D
    var address: String?
    var phone: String?
    var url: URL?
    var distanceMeters: CLLocationDistance?
    /// True when this came from bundled example data rather than a real search.
    var isSample: Bool = false

    var distanceLabel: String? {
        guard let distanceMeters else { return nil }
        let miles = distanceMeters / 1609.344
        if miles < 0.15 { return "a few minutes on foot" }
        if miles < 1 { return String(format: "%.1f mi", miles) }
        return String(format: "%.0f mi", miles)
    }

    func mapItem() -> MKMapItem {
        let placemark = MKPlacemark(coordinate: coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = name
        item.phoneNumber = phone
        item.url = url
        return item
    }

    static func == (lhs: FoodResource, rhs: FoodResource) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
