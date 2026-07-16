import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchases: PurchaseManager

    @State private var isScanning = false
    @State private var showPaywall = false
    @State private var selectedDocument: ScannedDocument?
    @State private var stampingPageCount: Int?
    @State private var pendingDocument: ScannedDocument?

    private static let freeDocumentLimit = 3

    var body: some View {
        NavigationStack {
            ZStack {
                Color("PaperBackground").ignoresSafeArea()

                Group {
                    if store.documents.isEmpty {
                        emptyState
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 14) {
                                ForEach(store.documents) { doc in
                                    Button {
                                        selectedDocument = doc
                                    } label: {
                                        DocumentRow(document: doc)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            store.delete(doc)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .padding(.bottom, 90)
                        }
                    }
                }
            }
            .navigationTitle("Scanly")
            .safeAreaInset(edge: .bottom) {
                Button(action: beginScan) {
                    Label("Scan Document", systemImage: "camera.fill")
                        .font(.system(.headline, design: .serif))
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: Color.accentColor.opacity(0.35), radius: 12, y: 6)
                .padding()
            }
            .fullScreenCover(isPresented: $isScanning) {
                ScannerView(
                    onFinish: { images in
                        isScanning = false
                        guard !images.isEmpty else { return }
                        let doc = store.addDocument(pages: images)
                        pendingDocument = doc
                        stampingPageCount = doc.pageCount
                    },
                    onCancel: {
                        isScanning = false
                    }
                )
                .ignoresSafeArea()
            }
            .fullScreenCover(item: Binding(
                get: { stampingPageCount.map { StampToken(count: $0) } },
                set: { _ in }
            )) { token in
                StampSuccessView(pageCount: token.count) {
                    stampingPageCount = nil
                    selectedDocument = pendingDocument
                    pendingDocument = nil
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .sheet(item: $selectedDocument) { doc in
                DocumentDetailView(document: doc)
            }
        }
        .tint(Color.accentColor)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Color.accentColor.opacity(0.3), lineWidth: 2)
                    .frame(width: 120, height: 120)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.accentColor)
            }
            Text("Scan your first document")
                .font(.system(.title3, design: .serif).bold())
                .foregroundStyle(Color("InkColor"))
            Text("Receipts, notes, IDs, whiteboards — every scan gets a satisfying stamp of approval.")
                .font(.subheadline)
                .foregroundStyle(Color("InkColor").opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func beginScan() {
        if !purchases.isPro && store.documents.count >= Self.freeDocumentLimit {
            showPaywall = true
            return
        }
        isScanning = true
    }
}

private struct StampToken: Identifiable {
    let count: Int
    var id: Int { count }
}

private struct DocumentRow: View {
    let document: ScannedDocument

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color("CardColor"))
                .frame(width: 44, height: 56)
                .overlay {
                    Image(systemName: "doc.text.fill")
                        .foregroundStyle(Color.accentColor.opacity(0.7))
                }
                .shadow(color: .black.opacity(0.06), radius: 3, y: 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(document.name)
                    .font(.system(.body, design: .serif).weight(.semibold))
                    .foregroundStyle(Color("InkColor"))
                Text("\(document.pageCount) page\(document.pageCount == 1 ? "" : "s") · \(document.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(Color("InkColor").opacity(0.55))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Color("InkColor").opacity(0.3))
        }
        .padding(12)
        .background(Color("CardColor"), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 3)
    }
}

#Preview {
    ContentView()
        .environmentObject(DocumentStore())
        .environmentObject(PurchaseManager())
}
