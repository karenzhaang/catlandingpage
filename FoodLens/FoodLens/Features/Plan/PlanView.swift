import SwiftUI

/// The plan itself. Meals, what each costs, and what is left over.
struct PlanView: View {
    @EnvironmentObject private var state: AppState
    @State private var showingBudget = false

    var body: some View {
        NavigationStack {
            Group {
                if let plan = state.plan {
                    content(for: plan)
                } else {
                    emptyState
                }
            }
            .background(Color.fBackground)
            .navigationTitle("Meals")
            .toolbar {
                if state.plan != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await state.makePlan() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("Make a new plan")
                        .disabled(state.planningStatus == .working)
                    }
                }
            }
            .sheet(isPresented: $showingBudget) { BudgetSheet() }
        }
    }

    private func content(for plan: MealPlan) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                summaryCard(plan)

                ForEach(plan.meals) { meal in
                    NavigationLink {
                        MealDetailView(meal: meal, plan: plan)
                    } label: {
                        MealCard(meal: meal)
                    }
                    .buttonStyle(.plain)
                }

                nutritionCard(plan)

                if !plan.resourceSuggestions.isEmpty {
                    resourceCard(plan)
                }

                if !plan.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(plan.notes, id: \.self) { note in
                            Text(note)
                                .font(.footnote)
                                .foregroundStyle(Color.fMuted)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                provenance(plan)
            }
            .padding(20)
        }
    }

    private func summaryCard(_ plan: MealPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(plan.title).font(.title2.weight(.semibold))
            Text(plan.summary).font(.subheadline).foregroundStyle(Color.fMuted)

            Divider().background(Color.fLine)

            HStack {
                figure("Shopping", Money.approximate(plan.estimatedTotalCost))
                Spacer()
                figure("Servings", "\(plan.totalServings)")
                Spacer()
                figure("Left over", Money.string(max(plan.remaining(against: state.budget), 0)))
            }

            Button {
                showingBudget = true
            } label: {
                Text("Budget: \(state.budget.summary)")
                    .font(.caption)
                    .foregroundStyle(Color.fGreen)
            }
        }
        .card()
    }

    private func figure(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.headline)
            Text(label).font(.caption).foregroundStyle(Color.fMuted)
        }
    }

    private func nutritionCard(_ plan: MealPlan) -> some View {
        let snapshot = NutritionCoach.snapshot(for: plan)
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "What this gives you", subtitle: snapshot.summary)
            WrapLayout(spacing: 8) {
                ForEach(snapshot.covered) { element in
                    Chip(text: element.name, systemImage: "checkmark")
                }
                ForEach(snapshot.couldAdd) { element in
                    Chip(text: element.name, systemImage: "plus", tint: .fMuted, background: .fBackground)
                }
            }
            ForEach(snapshot.covered) { element in
                Text("\(element.name). \(element.plainLanguage)")
                    .font(.footnote)
                    .foregroundStyle(Color.fMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .card()
    }

    private func resourceCard(_ plan: MealPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Worth knowing", subtitle: nil)
            ForEach(plan.resourceSuggestions, id: \.self) { line in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "mappin.circle")
                        .foregroundStyle(Color.fBlue)
                    Text(line).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .card()
    }

    private func provenance(_ plan: MealPlan) -> some View {
        VStack(spacing: 4) {
            Text("\(plan.source.label), \(plan.generatedAt.formatted(date: .abbreviated, time: .shortened))")
            if case .failed(let message) = state.planningStatus {
                Text(message)
            }
            Text("Every price here is an estimate.")
        }
        .font(.caption2)
        .foregroundStyle(Color.fMuted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 40))
                .foregroundStyle(Color.fMuted)
            Text("No plan yet")
                .font(.title3.weight(.semibold))
            Text("Add what you have in the Kitchen tab, set a budget, and press Make a plan.")
                .font(.subheadline)
                .foregroundStyle(Color.fMuted)
                .multilineTextAlignment(.center)
            Button {
                Task { await state.makePlan() }
            } label: {
                if state.planningStatus == .working {
                    ProgressView().tint(.white)
                } else {
                    Text("Make a plan now")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(state.planningStatus == .working)
            .padding(.top, 4)
        }
        .padding(32)
    }
}

struct MealCard: View {
    var meal: Meal

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(meal.name)
                    .font(.headline)
                    .foregroundStyle(Color.fInk)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Color.fMuted)
            }

            HStack(spacing: 14) {
                Label("\(meal.servings) servings", systemImage: "person.2")
                Label("\(meal.prepMinutes) min", systemImage: "clock")
                Label(Money.string(meal.estimatedCostPerServing) + " a serving", systemImage: "tag")
            }
            .font(.caption)
            .foregroundStyle(Color.fMuted)

            if meal.needsNothingNew {
                Chip(text: "Nothing to buy", systemImage: "checkmark.circle")
            } else {
                Text("Needs " + meal.shoppingList.map(\.name).joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(Color.fMuted)
                    .lineLimit(2)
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
}

#Preview {
    PlanView().environmentObject(AppState(store: InMemoryStore()))
}
