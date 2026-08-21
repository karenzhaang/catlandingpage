import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Plan on this phone only", isOn: $state.settings.preferOnDevicePlanner)
                    TextField("https://your-relay.example/plan", text: $state.settings.relayURLString)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .disabled(state.settings.preferOnDevicePlanner)
                } header: {
                    Text("Planning")
                } footer: {
                    Text("Left alone, plans are built on the phone from a built in recipe set, with no network at all. Point it at a relay you run and plans are written by Claude instead. The relay holds the API key, so the key is never inside the app. Only words are sent: what you have, your budget, and your dietary needs. Never photos, never location, never anything that names you.")
                }

                Section("Your kitchen") {
                    LabeledContent("Items", value: "\(state.pantry.count)")
                    Button("Empty the kitchen list", role: .destructive) {
                        state.clearPantry()
                    }
                    .disabled(state.pantry.isEmpty)
                }

                Section {
                    Button("Forget the current plan", role: .destructive) {
                        state.plan = nil
                    }
                    .disabled(state.plan == nil)
                } footer: {
                    Text("Everything this app stores lives on this device. There is no account and nothing is sent anywhere for analytics.")
                }

                Section("About") {
                    Text("FoodLens finds meals inside a budget, reads what you already have from a photo, and points at food resources nearby. It does not count calories, grade food, or ask anyone to justify anything.")
                        .font(.footnote)
                        .foregroundStyle(Color.fMuted)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView().environmentObject(AppState(store: InMemoryStore()))
}
