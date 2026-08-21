import SwiftUI

struct RootView: View {
    @EnvironmentObject private var state: AppState
    @State private var selection: Tab = .kitchen
    @State private var showingWelcome = false

    enum Tab: Hashable {
        case kitchen, meals, nearby
    }

    var body: some View {
        TabView(selection: $selection) {
            KitchenView(onPlanned: { selection = .meals })
                .tabItem { Label("Kitchen", systemImage: "basket") }
                .tag(Tab.kitchen)

            PlanView()
                .tabItem { Label("Meals", systemImage: "list.bullet.rectangle") }
                .tag(Tab.meals)

            NearbyView()
                .tabItem { Label("Nearby", systemImage: "mappin.and.ellipse") }
                .tag(Tab.nearby)
        }
        .sheet(isPresented: $showingWelcome) {
            WelcomeView { state.settings.hasSeenWelcome = true; showingWelcome = false }
                .interactiveDismissDisabled()
        }
        .onAppear {
            if !state.settings.hasSeenWelcome { showingWelcome = true }
        }
    }
}

/// Shown once. It exists to set expectations, not to collect anything.
struct WelcomeView: View {
    var onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("FoodLens")
                        .font(.largeTitle.weight(.bold))
                    Text("Food you can make, for money you actually have.")
                        .font(.title3)
                        .foregroundStyle(Color.fMuted)
                }

                VStack(alignment: .leading, spacing: 18) {
                    point(
                        icon: "camera",
                        title: "Photograph what you have",
                        body: "Point the camera at a shelf, a bag, or a receipt. The photo stays on your phone."
                    )
                    point(
                        icon: "dollarsign.circle",
                        title: "Say what you can spend",
                        body: "Any number is a real number. The plan is built to fit under it, not around it."
                    )
                    point(
                        icon: "mappin.and.ellipse",
                        title: "See what is nearby",
                        body: "Food banks, pantries, community fridges, markets that take EBT. No sign up, no eligibility questions."
                    )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("What this app does not do")
                        .font(.headline)
                    Text("It does not count calories, grade your food, or tell you what you should have done differently. It has no account and no analytics, and nothing you photograph leaves the device.")
                        .font(.subheadline)
                        .foregroundStyle(Color.fMuted)
                }
                .card()

                Button("Start", action: onDone)
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(20)
        }
        .background(Color.fBackground)
    }

    private func point(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.fGreen)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(body).font(.subheadline).foregroundStyle(Color.fMuted)
            }
        }
    }
}

#Preview {
    RootView().environmentObject(AppState(store: InMemoryStore()))
}
