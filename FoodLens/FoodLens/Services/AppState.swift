import CoreLocation
import Foundation
import SwiftUI

/// The one object every screen reads from.
@MainActor
final class AppState: ObservableObject {

    enum PlanningStatus: Equatable {
        case idle
        case working
        case failed(String)
    }

    @Published var pantry: [Ingredient] { didSet { persist() } }
    @Published var budget: Budget { didSet { persist() } }
    @Published var needs: DietaryNeeds { didSet { persist() } }
    @Published var plan: MealPlan? { didSet { persist() } }
    @Published var settings: PersistedState.Settings { didSet { persist() } }

    @Published var planningStatus: PlanningStatus = .idle
    @Published var resources: [FoodResource] = []
    @Published var isSearchingResources = false
    @Published var resourcesAreExamples = false

    let location = LocationProvider()

    private let store: StateStoring
    private let resourceService = FoodResourceService()
    private var isLoading = true

    init(store: StateStoring = UserDefaultsStore()) {
        self.store = store
        let loaded = store.load()
        pantry = loaded.pantry
        budget = loaded.budget
        needs = loaded.needs
        plan = loaded.lastPlan
        settings = loaded.settings
        isLoading = false
    }

    private func persist() {
        guard !isLoading else { return }
        store.save(PersistedState(pantry: pantry, budget: budget, needs: needs, lastPlan: plan, settings: settings))
    }

    // MARK: Pantry

    func add(_ ingredients: [Ingredient]) {
        pantry = (pantry + ingredients).mergedByName()
    }

    func remove(_ ingredient: Ingredient) {
        pantry.removeAll { $0.id == ingredient.id }
    }

    func clearPantry() {
        pantry = []
    }

    // MARK: Planning

    /// The planner used for the next request. Built fresh each time so a changed
    /// setting takes effect immediately.
    private var planner: MealPlanner {
        var planner = MealPlanner()
        if !settings.preferOnDevicePlanner, let url = settings.relayURL {
            planner.remote = ClaudeMealPlanner(client: ClaudeClient(configuration: .relay(url)))
        } else if !settings.preferOnDevicePlanner, let key = DeveloperSecrets.claudeAPIKey {
            planner.remote = ClaudeMealPlanner(client: ClaudeClient(configuration: .direct(apiKey: key)))
        }
        return planner
    }

    func makePlan(mealCount: Int = 3) async {
        planningStatus = .working
        let request = PlanRequest(
            pantry: pantry,
            budget: budget,
            needs: needs,
            mealCount: mealCount,
            nearbyResourceKinds: Array(Set(resources.filter { !$0.isSample }.map(\.category))).sorted { $0.rawValue < $1.rawValue }
        )
        let planner = self.planner
        do {
            let made = try await planner.plan(for: request)
            plan = made
            if made.source == .onDevice, let error = planner.diagnostics.lastRemoteError {
                planningStatus = .failed(error)
            } else {
                planningStatus = .idle
            }
        } catch {
            planningStatus = .failed(error.localizedDescription)
        }
    }

    var canPlan: Bool { budget.amount > 0 }

    // MARK: Resources

    func loadResources(categories: [FoodResource.Category] = FoodResource.Category.allCases) async {
        isSearchingResources = true
        defer { isSearchingResources = false }

        guard let coordinate = await location.currentLocation()?.coordinate else {
            resources = FoodResourceService.exampleResources()
            resourcesAreExamples = true
            return
        }
        let found = await resourceService.search(near: coordinate, categories: categories)
        if found.isEmpty {
            resources = FoodResourceService.exampleResources()
            resourcesAreExamples = true
        } else {
            resources = found
            resourcesAreExamples = false
        }
    }
}

/// Reads a key from the app's environment for local development only.
///
/// An API key inside a shipped iOS app is readable by anyone with the .ipa, so
/// this path is compiled out of release builds. Production goes through a relay
/// you host, set in Settings.
enum DeveloperSecrets {
    static var claudeAPIKey: String? {
        #if DEBUG
        let key = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"] ?? ""
        return key.isEmpty ? nil : key
        #else
        return nil
        #endif
    }
}
