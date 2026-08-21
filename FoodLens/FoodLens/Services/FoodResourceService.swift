import CoreLocation
import Foundation
import MapKit

/// Finds places nearby that have food.
///
/// MapKit has no "food bank" category, so this runs one local search per phrase
/// and labels the results by which phrase found them. That is imprecise, and the
/// UI says so rather than pretending otherwise. Hours and eligibility are not in
/// MapKit at all, so the app shows a phone number and a "call first" line instead
/// of inventing opening times.
struct FoodResourceService {

    var searchRadiusMeters: CLLocationDistance = 8_000

    func search(
        near coordinate: CLLocationCoordinate2D,
        categories: [FoodResource.Category] = FoodResource.Category.allCases
    ) async -> [FoodResource] {
        let region = MKCoordinateRegion(center: coordinate, latitudinalMeters: searchRadiusMeters, longitudinalMeters: searchRadiusMeters)
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

        var collected: [FoodResource] = []
        // Searches run one at a time on purpose. MapKit throttles bursts and
        // starts returning empty results, which looks like "there is nothing
        // near you", which is the worst possible thing for this app to say.
        for category in categories {
            for term in category.searchTerms {
                let found = await runSearch(term: term, region: region, category: category, origin: origin)
                collected.append(contentsOf: found)
            }
        }
        return Self.deduplicated(collected).sorted { ($0.distanceMeters ?? .greatestFiniteMagnitude) < ($1.distanceMeters ?? .greatestFiniteMagnitude) }
    }

    private func runSearch(
        term: String,
        region: MKCoordinateRegion,
        category: FoodResource.Category,
        origin: CLLocation
    ) async -> [FoodResource] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = term
        request.region = region
        request.resultTypes = [.pointOfInterest]

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.compactMap { item in
                guard let name = item.name, let location = item.placemark.location else { return nil }
                let distance = location.distance(from: origin)
                guard distance <= searchRadiusMeters * 1.5 else { return nil }
                return FoodResource(
                    id: Self.identifier(for: item),
                    name: name,
                    category: Self.refinedCategory(for: item, searchedAs: category),
                    coordinate: item.placemark.coordinate,
                    address: Self.address(for: item.placemark),
                    phone: item.phoneNumber,
                    url: item.url,
                    distanceMeters: distance
                )
            }
        } catch {
            // A failed search is not worth an alert. The other terms may work.
            return []
        }
    }

    /// A place found under "grocery store" that is called "Northside Food Bank"
    /// is a food bank. Names carry more signal than the query that found them.
    static func refinedCategory(for item: MKMapItem, searchedAs fallback: FoodResource.Category) -> FoodResource.Category {
        let name = (item.name ?? "").lowercased()
        if name.contains("food bank") { return .foodBank }
        if name.contains("pantry") { return .pantry }
        if name.contains("fridge") { return .communityFridge }
        if name.contains("soup kitchen") || name.contains("meal program") { return .freeMeal }
        if name.contains("farmers market") || name.contains("farmer's market") { return .farmersMarket }
        if name.contains("wic") { return .wic }
        if item.pointOfInterestCategory == .foodMarket && fallback == .groceryEBT { return .groceryEBT }
        return fallback
    }

    static func identifier(for item: MKMapItem) -> String {
        let coordinate = item.placemark.coordinate
        return "\(item.name ?? "place")|\(String(format: "%.4f", coordinate.latitude)),\(String(format: "%.4f", coordinate.longitude))"
    }

    static func address(for placemark: MKPlacemark) -> String? {
        let parts = [placemark.subThoroughfare, placemark.thoroughfare, placemark.locality]
            .compactMap { $0 }
        guard !parts.isEmpty else { return placemark.title }
        return parts.joined(separator: " ")
    }

    /// The same building turns up under several search terms.
    static func deduplicated(_ resources: [FoodResource]) -> [FoodResource] {
        var seen = Set<String>()
        var out: [FoodResource] = []
        for resource in resources where !seen.contains(resource.id) {
            seen.insert(resource.id)
            out.append(resource)
        }
        return out
    }

    /// Shown when location is off, so the screen can be understood before anyone
    /// grants anything. Everything here is openly fictional and marked as such
    /// in the UI, because a made up address sends somebody on a bus ride for
    /// nothing.
    static func exampleResources() -> [FoodResource] {
        let center = CLLocationCoordinate2D(latitude: 47.6553, longitude: -122.3035)
        func offset(_ dLat: Double, _ dLon: Double) -> CLLocationCoordinate2D {
            CLLocationCoordinate2D(latitude: center.latitude + dLat, longitude: center.longitude + dLon)
        }
        return [
            FoodResource(id: "sample-1", name: "Example Community Food Bank", category: .foodBank, coordinate: offset(0.004, 0.002), address: "Example data, not a real place", phone: nil, url: nil, distanceMeters: 520, isSample: true),
            FoodResource(id: "sample-2", name: "Example Campus Pantry", category: .pantry, coordinate: offset(-0.003, 0.004), address: "Example data, not a real place", phone: nil, url: nil, distanceMeters: 780, isSample: true),
            FoodResource(id: "sample-3", name: "Example Free Fridge", category: .communityFridge, coordinate: offset(0.002, -0.005), address: "Example data, not a real place", phone: nil, url: nil, distanceMeters: 1_100, isSample: true),
            FoodResource(id: "sample-4", name: "Example Neighborhood Market", category: .farmersMarket, coordinate: offset(-0.006, -0.001), address: "Example data, not a real place", phone: nil, url: nil, distanceMeters: 1_600, isSample: true)
        ]
    }
}
