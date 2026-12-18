import SwiftUI
import StoreKit

public struct PaywallView: View {
    @ObservedObject var coordinator: HostCoordinator
    @Environment(\.dismiss) private var dismiss

    public init(coordinator: HostCoordinator) {
        self.coordinator = coordinator
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.yellow)
                    Text("Scout Regiment VIP")
                        .font(.title2.bold())
                    Text("Unlock ad-free play, daily stamina refills, and cloud backup.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 12)

                if coordinator.entitlements.isVip {
                    Label("VIP Active", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                } else if coordinator.products.isEmpty {
                    VStack(spacing: 8) {
                        Text("StoreKit products are not configured yet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Add a StoreKit Configuration file in Xcode to test sandbox purchases.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                } else {
                    VStack(spacing: 12) {
                        ForEach(coordinator.products, id: \.id) { product in
                            Button {
                                coordinator.purchase(sku: product.id)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(product.displayName)
                                            .font(.headline)
                                        Text(product.description)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(product.displayPrice)
                                        .font(.headline)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(.tint, in: Capsule())
                                        .foregroundStyle(.white)
                                }
                                .padding()
                                .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let message = coordinator.statusMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Spacer()

                VStack(spacing: 8) {
                    Button("Restore Purchases") {
                        coordinator.restorePurchases()
                    }
                    .font(.subheadline.weight(.medium))

                    Text("Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .navigationTitle("Membership")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
