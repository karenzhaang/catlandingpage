import Foundation

/// Everything the app remembers, in one file on the device.
///
/// No account, no server, no analytics. Somebody using this app is already
/// handing over enough information to the world.
struct PersistedState: Codable {
    var pantry: [Ingredient] = []
    var budget: Budget = .unset
    var needs: DietaryNeeds = DietaryNeeds()
    var lastPlan: MealPlan?
    var settings: Settings = Settings()

    struct Settings: Codable {
        /// A relay you host that holds the API key. Empty means on-device only.
        var relayURLString: String = ""
        /// Forces the on-device planner even when a relay is configured.
        var preferOnDevicePlanner = false
        var hasSeenWelcome = false

        var relayURL: URL? {
            let trimmed = relayURLString.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let url = URL(string: trimmed), url.scheme == "https" else { return nil }
            return url
        }
    }
}

protocol StateStoring {
    func load() -> PersistedState
    func save(_ state: PersistedState)
}

struct UserDefaultsStore: StateStoring {
    var defaults: UserDefaults = .standard
    var key = "foodlens.state.v1"

    func load() -> PersistedState {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return PersistedState()
        }
        return decoded
    }

    func save(_ state: PersistedState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }
}

/// Used by previews and tests so neither touches the real defaults.
struct InMemoryStore: StateStoring {
    final class Box: @unchecked Sendable { var state = PersistedState() }
    let box = Box()
    func load() -> PersistedState { box.state }
    func save(_ state: PersistedState) { box.state = state }
}
