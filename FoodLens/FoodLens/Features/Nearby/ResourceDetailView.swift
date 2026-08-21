import MapKit
import SwiftUI

struct ResourceDetailView: View {
    var resource: FoodResource
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Chip(text: resource.category.title, systemImage: resource.category.symbol)
                        Text(resource.name).font(.title2.weight(.semibold))
                        if let address = resource.address {
                            Text(address).font(.subheadline).foregroundStyle(Color.fMuted)
                        }
                        if let distance = resource.distanceLabel {
                            Text(distance).font(.caption).foregroundStyle(Color.fMuted)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("What usually happens").font(.headline)
                        Text(resource.category.whatToExpect)
                            .font(.subheadline)
                            .foregroundStyle(Color.fInk)
                    }
                    .card()

                    VStack(spacing: 10) {
                        Button {
                            resource.mapItem().openInMaps(launchOptions: [
                                MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
                            ])
                        } label: {
                            Label("Directions", systemImage: "arrow.triangle.turn.up.right.circle")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(resource.isSample)

                        if let phone = resource.phone, let url = phoneURL(phone) {
                            Link(destination: url) {
                                Label("Call \(phone)", systemImage: "phone")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.fGreen)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.fSoftGreen)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }

                        if let url = resource.url {
                            Link(destination: url) {
                                Label("Website", systemImage: "safari")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.fGreen)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.fSoftGreen)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }

                    Text(resource.isSample
                         ? "This is example data used to show the screen. It is not a real place, so directions are turned off."
                         : "Hours change often and are not in the map data, so calling first can save a trip. Nothing here checks whether you qualify for anything.")
                        .font(.caption)
                        .foregroundStyle(Color.fMuted)
                }
                .padding(20)
            }
            .background(Color.fBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func phoneURL(_ phone: String) -> URL? {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        return URL(string: "tel://\(digits)")
    }
}
