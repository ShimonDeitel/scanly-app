import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var isPurchasing = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color("PaperBackground").ignoresSafeArea()
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .stroke(Color.accentColor, lineWidth: 4)
                            .frame(width: 92, height: 92)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(Color.accentColor)
                    }
                    Text("Scanly Pro")
                        .font(.system(.largeTitle, design: .serif).bold())
                        .foregroundStyle(Color("InkColor"))
                    Text("One-time purchase. Yours forever. No subscription.")
                        .font(.subheadline)
                        .foregroundStyle(Color("InkColor").opacity(0.6))
                }
                .padding(.top, 24)

                VStack(alignment: .leading, spacing: 18) {
                    FeatureRow(icon: "infinity", title: "Unlimited scans", subtitle: "No cap on how many documents you keep.")
                    FeatureRow(icon: "doc.richtext", title: "Export as PDF", subtitle: "Turn any scan into a clean, shareable PDF.")
                    FeatureRow(icon: "text.viewfinder", title: "Copy text (OCR)", subtitle: "Pull the text out of any scan instantly.")
                }
                .padding(20)
                .background(Color("CardColor"), in: RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        Task {
                            isPurchasing = true
                            let success = await purchases.purchase()
                            isPurchasing = false
                            if success { dismiss() }
                        }
                    } label: {
                        HStack {
                            if isPurchasing {
                                ProgressView().tint(.white)
                            } else {
                                Text(buttonTitle)
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .disabled(isPurchasing || purchases.product == nil)

                    Button("Restore Purchase") {
                        Task { await purchases.restore() }
                    }
                    .font(.footnote)
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var buttonTitle: String {
        if let product = purchases.product {
            return "Unlock Pro — \(product.displayPrice)"
        }
        return "Unlock Pro"
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(Color("InkColor"))
                Text(subtitle).font(.caption).foregroundStyle(Color("InkColor").opacity(0.55))
            }
        }
    }
}

#Preview {
    PaywallView()
        .environmentObject(PurchaseManager())
}
