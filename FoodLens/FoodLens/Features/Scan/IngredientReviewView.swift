import SwiftUI

/// The step between the camera and the pantry.
///
/// The recognizer is a suggestion. Nothing it found is added until a person
/// looks at it, because a wrong ingredient turns into a wasted trip.
struct IngredientReviewView: View {
    var payload: KitchenView.ReviewPayload
    var onConfirm: ([Ingredient]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var items: [Editable] = []
    @State private var newName = ""

    struct Editable: Identifiable {
        let id = UUID()
        var ingredient: Ingredient
        var isOn: Bool
    }

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    Section {
                        emptyState
                    }
                }

                if !items.isEmpty {
                    Section {
                        ForEach($items) { $item in
                            row($item)
                        }
                    } header: {
                        Text(payload.intent == .receipt ? "Found on the receipt" : "Found in the photo")
                    } footer: {
                        Text("Tap anything wrong to turn it off. You can rename it too.")
                    }
                }

                Section("Add something it missed") {
                    HStack {
                        TextField("Name", text: $newName)
                            .submitLabel(.done)
                            .onSubmit(addTyped)
                        Button("Add", action: addTyped)
                            .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                if let receipt = payload.receipt, let total = receipt.total {
                    Section("Receipt total") {
                        LabeledContent("Total", value: Money.string(total))
                        Text("Prices from your own receipt beat any estimate this app can make.")
                            .font(.caption)
                            .foregroundStyle(Color.fMuted)
                    }
                }
            }
            .navigationTitle("Check the list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add \(selectedCount)") {
                        onConfirm(items.filter(\.isOn).map(\.ingredient))
                        dismiss()
                    }
                    .disabled(selectedCount == 0)
                }
            }
            .onAppear {
                if items.isEmpty {
                    items = payload.ingredients.map { Editable(ingredient: $0, isOn: !$0.isLowConfidence) }
                }
            }
        }
    }

    private var selectedCount: Int { items.filter(\.isOn).count }

    private func row(_ item: Binding<Editable>) -> some View {
        HStack(spacing: 12) {
            Button {
                item.wrappedValue.isOn.toggle()
            } label: {
                Image(systemName: item.wrappedValue.isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.wrappedValue.isOn ? Color.fGreen : Color.fMuted)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                TextField("Name", text: item.ingredient.name)
                    .font(.body)
                HStack(spacing: 6) {
                    Text(item.wrappedValue.ingredient.source.label)
                    if let confidence = item.wrappedValue.ingredient.confidence, confidence < 0.5 {
                        Text("not sure about this one")
                    }
                }
                .font(.caption)
                .foregroundStyle(Color.fMuted)
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(payload.intent == .receipt
                 ? "No food lines came off that receipt."
                 : "Nothing recognizable in that photo.")
                .font(.headline)
            Text("This happens with dim light, glare, or a full cupboard shot from far away. Try one shelf at a time, or type the items in below. Neither is a worse way to use the app.")
                .font(.subheadline)
                .foregroundStyle(Color.fMuted)
            if !payload.rawLabels.isEmpty {
                Text("The camera saw: " + payload.rawLabels.prefix(5).joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(Color.fMuted)
            }
        }
        .padding(.vertical, 6)
    }

    private func addTyped() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        items.append(Editable(ingredient: Ingredient(name: name.displayCased(), source: .manual), isOn: true))
        newName = ""
    }
}
