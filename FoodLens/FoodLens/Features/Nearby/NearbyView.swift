import MapKit
import SwiftUI

/// Places nearby with food, on a map and in a list.
///
/// The list is the important half. A map is pleasant, but a phone number and a
/// plain sentence about what happens when you walk in is what actually gets
/// somebody through a door.
struct NearbyView: View {
    @EnvironmentObject private var state: AppState
    @State private var camera: MapCameraPosition = .automatic
    @State private var selected: FoodResource?
    @State private var activeCategories: Set<FoodResource.Category> = Set(FoodResource.Category.allCases)
    @State private var hasLoaded = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                map
                    .frame(height: 240)
                filters
                list
            }
            .background(Color.fBackground)
            .navigationTitle("Nearby")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await reload() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Search again")
                    .disabled(state.isSearchingResources)
                }
            }
            .sheet(item: $selected) { resource in
                ResourceDetailView(resource: resource)
                    .presentationDetents([.medium, .large])
            }
            .task {
                guard !hasLoaded else { return }
                hasLoaded = true
                state.location.requestPermission()
                await reload()
            }
        }
    }

    private var visible: [FoodResource] {
        state.resources.filter { activeCategories.contains($0.category) }
    }

    private var map: some View {
        Map(position: $camera) {
            UserAnnotation()
            ForEach(visible) { resource in
                Annotation(resource.name, coordinate: resource.coordinate) {
                    Button {
                        selected = resource
                    } label: {
                        Image(systemName: resource.category.symbol)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(7)
                            .background(tint(for: resource.category))
                            .clipShape(Circle())
                    }
                }
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .overlay(alignment: .bottom) {
            if state.resourcesAreExamples {
                Text("Example places, not real ones. Turn on location to search around you.")
                    .font(.caption2)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.fSurface.opacity(0.95))
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
            }
        }
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FoodResource.Category.allCases) { category in
                    let isOn = activeCategories.contains(category)
                    Button {
                        if isOn { activeCategories.remove(category) } else { activeCategories.insert(category) }
                    } label: {
                        Chip(
                            text: category.title,
                            systemImage: category.symbol,
                            tint: isOn ? .white : .fMuted,
                            background: isOn ? tint(for: category) : Color.fSurface
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color.fBackground)
    }

    private var list: some View {
        Group {
            if state.isSearchingResources && state.resources.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Looking around you").font(.subheadline).foregroundStyle(Color.fMuted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if visible.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(visible) { resource in
                            Button { selected = resource } label: { row(resource) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private func row(_ resource: FoodResource) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: resource.category.symbol)
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(tint(for: resource.category))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(resource.name).font(.headline).foregroundStyle(Color.fInk)
                HStack(spacing: 8) {
                    Text(resource.category.title)
                    if let distance = resource.distanceLabel {
                        Text(distance)
                    }
                    if resource.isSample {
                        Text("example")
                    }
                }
                .font(.caption)
                .foregroundStyle(Color.fMuted)
                if let address = resource.address {
                    Text(address).font(.caption).foregroundStyle(Color.fMuted)
                }
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "mappin.slash")
                .font(.system(size: 34))
                .foregroundStyle(Color.fMuted)
            Text(state.location.isDenied ? "Location is off" : "Nothing came back")
                .font(.headline)
            Text(state.location.isDenied
                 ? "The map needs a rough location to search around. You can turn it on in Settings, or use the plan without it."
                 : "Map data for food assistance is patchy in a lot of places. Dialing 211 reaches a person who knows the local list.")
                .font(.subheadline)
                .foregroundStyle(Color.fMuted)
                .multilineTextAlignment(.center)
            if let url = URL(string: "tel://211") {
                Link("Call 211", destination: url)
                    .font(.subheadline.weight(.semibold))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reload() async {
        await state.loadResources()
        if let first = state.resources.first {
            camera = .region(MKCoordinateRegion(
                center: first.coordinate,
                latitudinalMeters: 4_000,
                longitudinalMeters: 4_000
            ))
        }
    }

    private func tint(for category: FoodResource.Category) -> Color {
        switch category {
        case .foodBank, .pantry: return .fGreen
        case .communityFridge, .freeMeal: return .fBlue
        case .farmersMarket, .groceryEBT: return .fSquash
        case .wic, .schoolMeals: return .fMuted
        }
    }
}

#Preview {
    NearbyView().environmentObject(AppState(store: InMemoryStore()))
}
