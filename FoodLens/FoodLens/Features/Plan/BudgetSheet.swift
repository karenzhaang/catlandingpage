import SwiftUI

/// Editing the budget and the constraints around it.
///
/// The wording avoids asking anyone to justify a number. It is their number.
struct BudgetSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text(currencySymbol)
                            .foregroundStyle(Color.fMuted)
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.semibold))
                    }
                    Picker("For", selection: $state.budget.period) {
                        ForEach(Budget.Period.allCases) { period in
                            Text(period.label).tag(period)
                        }
                    }
                    Stepper("Feeding \(state.budget.householdSize) \(state.budget.householdSize == 1 ? "person" : "people")",
                            value: $state.budget.householdSize, in: 1...12)
                } header: {
                    Text("Money for food")
                } footer: {
                    Text("That comes to \(Money.string(state.budget.perPersonPerDay)) a day per person. The plan is built to land under the total, not at it.")
                }

                Section("Needs") {
                    Toggle("Vegetarian", isOn: $state.needs.vegetarian)
                    Toggle("Vegan", isOn: $state.needs.vegan)
                    Toggle("Halal", isOn: $state.needs.halal)
                    Toggle("Kosher", isOn: $state.needs.kosher)
                    Toggle("No pork", isOn: $state.needs.noPork)
                    Toggle("No dairy", isOn: $state.needs.noDairy)
                    Toggle("No nuts", isOn: $state.needs.noNuts)
                    Toggle("No gluten", isOn: $state.needs.noGluten)
                    Toggle("Lower sodium", isOn: $state.needs.lowSodium)
                    TextField("Anything else", text: $state.needs.notes, axis: .vertical)
                }

                Section {
                    Toggle("Stove", isOn: $state.needs.hasStove)
                    Toggle("Oven", isOn: $state.needs.hasOven)
                    Toggle("Microwave", isOn: $state.needs.hasMicrowave)
                    Toggle("Refrigerator", isOn: $state.needs.hasRefrigerator)
                } header: {
                    Text("Kitchen")
                } footer: {
                    Text("If none of these are on, every meal will be something you can eat without cooking.")
                }
            }
            .navigationTitle("Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        commitAmount()
                        dismiss()
                    }
                }
            }
            .onAppear {
                amountText = state.budget.amount == 0 ? "" : String(format: "%.2f", state.budget.amount)
            }
            .onDisappear(perform: commitAmount)
        }
    }

    private var currencySymbol: String {
        Locale.current.currencySymbol ?? "$"
    }

    private func commitAmount() {
        let cleaned = amountText.replacingOccurrences(of: ",", with: ".")
            .filter { $0.isNumber || $0 == "." }
        if let value = Double(cleaned), value >= 0 {
            state.budget.amount = value
        }
    }
}

#Preview {
    BudgetSheet().environmentObject(AppState(store: InMemoryStore()))
}
