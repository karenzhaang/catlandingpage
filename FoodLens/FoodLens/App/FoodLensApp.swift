import SwiftUI

@main
struct FoodLensApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .tint(.fGreen)
        }
    }
}
