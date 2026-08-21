import SwiftUI

/// Home. What you have, what you can spend, and one button.
struct KitchenView: View {
    var onPlanned: () -> Void

    @EnvironmentObject private var state: AppState
    @State private var flow: Flow?
    @State private var review: ReviewPayload?
    @State private var typedName = ""
    @State private var isReading = false
    @State private var readingError: String?
    @State private var showingBudget = false
    @State private var showingSettings = false

    enum Flow: Identifiable {
        case camera(ScanIntent)
        case library(ScanIntent)
        var id: String {
            switch self {
            case .camera(let intent): return "camera-\(intent.rawValue)"
            case .library(let intent): return "library-\(intent.rawValue)"
            }
        }
    }

    enum ScanIntent: String {
        case ingredients, receipt
    }

    struct ReviewPayload: Identifiable {
        let id = UUID()
        var ingredients: [Ingredient]
        var intent: ScanIntent
        var receipt: ReceiptScanner.Reading?
        var rawLabels: [String]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    pantryCard
                    captureCard
                    budgetCard
                    planButton
                    if let readingError {
                        Text(readingError)
                            .font(.footnote)
                            .foregroundStyle(Color.fSquash)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(20)
            }
            .background(Color.fBackground)
            .navigationTitle("Kitchen")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showingBudget) { BudgetSheet() }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .sheet(item: $flow) { flow in
                switch flow {
                case .camera(let intent):
                    ImagePicker(
                        source: .camera,
                        onPicked: { handle($0, intent: intent) },
                        onFinish: { flow = nil }
                    )
                    .ignoresSafeArea()
                case .library(let intent):
                    ImagePicker(
                        source: .photoLibrary,
                        onPicked: { handle($0, intent: intent) },
                        onFinish: { flow = nil }
                    )
                    .ignoresSafeArea()
                }
            }
            .sheet(item: $review) { payload in
                IngredientReviewView(payload: payload) { confirmed in
                    state.add(confirmed)
                    review = nil
                }
            }
            .overlay {
                if isReading {
                    ReadingOverlay()
                }
            }
        }
    }

    // MARK: Pieces

    private var pantryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                title: "What you have",
                subtitle: state.pantry.isEmpty ? "Nothing yet. A photo is the fastest way." : "\(state.pantry.count) item\(state.pantry.count == 1 ? "" : "s")"
            )

            if !state.pantry.isEmpty {
                WrapLayout(spacing: 8) {
                    ForEach(state.pantry) { ingredient in
                        Button {
                            state.remove(ingredient)
                        } label: {
                            HStack(spacing: 6) {
                                Text(ingredient.name).font(.subheadline)
                                Image(systemName: "xmark").font(.caption2)
                            }
                            .foregroundStyle(Color.fInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.fSoftGreen)
                            .clipShape(Capsule())
                        }
                        .accessibilityLabel("Remove \(ingredient.name)")
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("Add something by name", text: $typedName)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.fBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .submitLabel(.done)
                    .onSubmit(addTyped)
                Button("Add", action: addTyped)
                    .font(.subheadline.weight(.semibold))
                    .disabled(typedName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .card()
    }

    private var captureCard: some View {
        VStack(spacing: 10) {
            Button {
                flow = .camera(.ingredients)
            } label: {
                Label("Photograph ingredients", systemImage: "camera")
            }
            .buttonStyle(PrimaryButtonStyle())

            HStack(spacing: 10) {
                Button {
                    flow = .camera(.receipt)
                } label: {
                    Label("Scan a receipt", systemImage: "doc.text.viewfinder")
                }
                .buttonStyle(QuietButtonStyle())

                Button {
                    flow = .library(.ingredients)
                } label: {
                    Label("From library", systemImage: "photo")
                }
                .buttonStyle(QuietButtonStyle())
            }

            Text("Photos are read on the phone and are not uploaded or saved.")
                .font(.caption)
                .foregroundStyle(Color.fMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var budgetCard: some View {
        Button {
            showingBudget = true
        } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Budget").font(.headline).foregroundStyle(Color.fInk)
                    Text(state.budget.summary)
                        .font(.subheadline)
                        .foregroundStyle(Color.fMuted)
                    Text("\(Money.string(state.budget.perPersonPerDay)) a day per person")
                        .font(.caption)
                        .foregroundStyle(Color.fMuted)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.fMuted)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private var planButton: some View {
        VStack(spacing: 8) {
            Button {
                Task {
                    await state.makePlan()
                    onPlanned()
                }
            } label: {
                if state.planningStatus == .working {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Working on it")
                    }
                } else {
                    Text(state.plan == nil ? "Make a plan" : "Make a new plan")
                }
            }
            .buttonStyle(PrimaryButtonStyle(tint: .fSquash))
            .disabled(state.planningStatus == .working || !state.canPlan)

            if state.pantry.isEmpty {
                Text("A plan works with an empty kitchen too. It just becomes a shopping list.")
                    .font(.caption)
                    .foregroundStyle(Color.fMuted)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: Actions

    private func addTyped() {
        let name = typedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        state.add([Ingredient(name: name.displayCased(), source: .manual)])
        typedName = ""
    }

    private func handle(_ image: UIImage, intent: ScanIntent) {
        isReading = true
        readingError = nil
        Task {
            defer { isReading = false }
            do {
                switch intent {
                case .ingredients:
                    let result = try await IngredientRecognizer().recognize(image)
                    review = ReviewPayload(ingredients: result.ingredients, intent: intent, receipt: nil, rawLabels: result.rawLabels)
                case .receipt:
                    let reading = try await ReceiptScanner().scan(image)
                    review = ReviewPayload(ingredients: reading.ingredients, intent: intent, receipt: reading, rawLabels: [])
                }
            } catch {
                readingError = "That photo could not be read. Try again with more light, or add the items by name."
            }
        }
    }
}

private struct ReadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                Text("Reading the photo").font(.subheadline)
            }
            .padding(24)
            .background(Color.fSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

#Preview {
    KitchenView(onPlanned: {}).environmentObject(AppState(store: InMemoryStore()))
}
