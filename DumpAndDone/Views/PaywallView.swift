import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var storeVM: StoreViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Hero
                    VStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(
                                LinearGradient(colors: [.orange, .yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                        Text("Unlock Pro")
                            .font(.largeTitle.bold())
                        Text("Process unlimited photos, every day.\nAll 5 film styles included.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    // Feature list
                    VStack(alignment: .leading, spacing: 14) {
                        FeatureRow(icon: "infinity", text: "Unlimited sessions per day")
                        FeatureRow(icon: "photo.stack.fill", text: "Process any batch size")
                        FeatureRow(icon: "camera.filters", text: "All 5 film styles (Fuji, Kodak, B&W, Warm, Cool)")
                        FeatureRow(icon: "iphone", text: "100% on-device — your photos stay private")
                    }
                    .padding(.horizontal, 32)

                    // Purchase options
                    VStack(spacing: 12) {
                        if let lifetime = storeVM.lifetimeProduct {
                            ProductButton(
                                title: "Lifetime Access",
                                subtitle: "Pay once, own forever",
                                price: lifetime.displayPrice,
                                isHighlighted: true
                            ) {
                                Task { await storeVM.purchase(lifetime) }
                            }
                        }

                        if let monthly = storeVM.monthlyProduct {
                            ProductButton(
                                title: "Monthly",
                                subtitle: "Cancel anytime",
                                price: "\(monthly.displayPrice)/mo",
                                isHighlighted: false
                            ) {
                                Task { await storeVM.purchase(monthly) }
                            }
                        }

                        if storeVM.products.isEmpty {
                            ProgressView("Loading…")
                                .padding()
                        }

                        Button("Restore Purchases") {
                            Task { await storeVM.restore() }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 24)

                    if let error = storeVM.purchaseError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    Text("Payment charged to your Apple ID. Subscription auto-renews monthly. Cancel anytime in Settings.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 24)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: storeVM.isPro) { _, isPro in
                if isPro { dismiss() }
            }
            .overlay {
                if storeVM.isPurchasing {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    ProgressView().tint(.white)
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}

struct ProductButton: View {
    let title: String
    let subtitle: String
    let price: String
    let isHighlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).opacity(0.8)
                }
                Spacer()
                Text(price).font(.headline.bold())
            }
            .padding()
            .background(isHighlighted
                ? LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                : LinearGradient(colors: [Color(.systemGray5), Color(.systemGray5)], startPoint: .leading, endPoint: .trailing)
            )
            .foregroundStyle(isHighlighted ? .white : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PaywallView()
        .environmentObject(StoreViewModel())
}
