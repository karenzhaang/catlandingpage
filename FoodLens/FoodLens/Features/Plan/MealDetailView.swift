import SwiftUI

struct MealDetailView: View {
    var meal: Meal
    var plan: MealPlan

    @State private var checked: Set<UUID> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if !meal.usesFromPantry.isEmpty { pantrySection }
                if !meal.shoppingList.isEmpty { shoppingSection }
                stepsSection
                nutritionSection
            }
            .padding(20)
        }
        .background(Color.fBackground)
        .navigationTitle(meal.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                figure("\(meal.servings)", "servings")
                figure("\(meal.prepMinutes) min", "hands on")
                figure(Money.string(meal.estimatedCostPerServing), "a serving")
            }
            if !meal.tags.isEmpty {
                WrapLayout(spacing: 6) {
                    ForEach(meal.tags, id: \.self) { tag in
                        Chip(text: tag, tint: .fSquash, background: .fSoftSquash)
                    }
                }
            }
        }
        .card()
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.headline)
            Text(label).font(.caption).foregroundStyle(Color.fMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pantrySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "From your kitchen", subtitle: nil)
            WrapLayout(spacing: 8) {
                ForEach(meal.usesFromPantry, id: \.self) { name in
                    Chip(text: name.displayCased(), systemImage: "checkmark")
                }
            }
        }
        .card()
    }

    private var shoppingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(
                title: "To buy",
                subtitle: Money.approximate(meal.shoppingCost) + " for this meal"
            )
            ForEach(meal.shoppingList) { item in
                Button {
                    if checked.contains(item.id) { checked.remove(item.id) } else { checked.insert(item.id) }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: checked.contains(item.id) ? "checkmark.square.fill" : "square")
                            .foregroundStyle(checked.contains(item.id) ? Color.fGreen : Color.fMuted)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(item.name)
                                    .strikethrough(checked.contains(item.id))
                                    .foregroundStyle(Color.fInk)
                                Spacer()
                                Text(Money.string(item.estimatedCost))
                                    .foregroundStyle(Color.fMuted)
                            }
                            .font(.body)
                            Text(item.quantity.isEmpty ? item.note : "\(item.quantity). \(item.note)")
                                .font(.caption)
                                .foregroundStyle(Color.fMuted)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "How", subtitle: nil)
            ForEach(Array(meal.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.fGreen)
                        .frame(width: 22, height: 22)
                        .background(Color.fSoftGreen)
                        .clipShape(Circle())
                    Text(step).font(.body)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .card()
    }

    private var nutritionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "What it gives you", subtitle: nil)
            Text(meal.nutritionNote)
                .font(.subheadline)
                .foregroundStyle(Color.fInk)
            Text("No calorie counts here, on purpose. Food that gets eaten beats food that gets measured.")
                .font(.caption)
                .foregroundStyle(Color.fMuted)
        }
        .card()
    }
}
