import SwiftUI
import SwiftGodotKit

public struct ContentView: View {
    @ObservedObject var coordinator: HostCoordinator

    public init(coordinator: HostCoordinator) {
        self.coordinator = coordinator
    }

    public var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.08, green: 0.09, blue: 0.08)
                .ignoresSafeArea()

            // Embedded Godot 4.7 game view (levi-strongest main.pck)
            GodotAppView()
                .ignoresSafeArea(.container, edges: .bottom)

            // Compact native status bar for PoC verification (Auth + Membership)
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(coordinator.profile.isAuthenticated ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(coordinator.profile.displayName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer()

                Button {
                    coordinator.openPaywall(source: "native_top_bar")
                } label: {
                    Label(
                        coordinator.entitlements.isVip ? "VIP" : "Upgrade",
                        systemImage: coordinator.entitlements.isVip ? "crown.fill" : "sparkles"
                    )
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        coordinator.entitlements.isVip ? Color.yellow.opacity(0.25) : Color.accentColor.opacity(0.25),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
        }
        .sheet(isPresented: $coordinator.isPaywallPresented) {
            PaywallView(coordinator: coordinator)
        }
    }
}
