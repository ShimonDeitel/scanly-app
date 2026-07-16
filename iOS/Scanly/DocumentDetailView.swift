import SwiftUI
import PDFKit

struct DocumentDetailView: View {
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    let document: ScannedDocument

    @State private var pages: [UIImage] = []
    @State private var showPaywall = false
    @State private var shareItems: [Any]?
    @State private var isRecognizingText = false
    @State private var recognizedText: String?
    @State private var newName: String = ""
    @State private var isRenaming = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { _, image in
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(radius: 2)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle(document.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            newName = document.name
                            isRenaming = true
                        } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        Button {
                            shareImages()
                        } label: {
                            Label("Share Images", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            exportPDF()
                        } label: {
                            Label(purchases.isPro ? "Export as PDF" : "Export as PDF (Pro)", systemImage: "doc.richtext")
                        }
                        Button {
                            copyText()
                        } label: {
                            Label(purchases.isPro ? "Copy Text (OCR)" : "Copy Text (Pro)", systemImage: "text.viewfinder")
                        }
                        Button(role: .destructive) {
                            store.delete(document)
                            dismiss()
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .overlay {
                if isRecognizingText {
                    ProgressView("Reading text…")
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .alert("Recognized Text", isPresented: .constant(recognizedText != nil), presenting: recognizedText) { text in
                Button("Copy") {
                    UIPasteboard.general.string = text
                    recognizedText = nil
                }
                Button("Close", role: .cancel) { recognizedText = nil }
            } message: { text in
                Text(text)
            }
            .alert("Rename Document", isPresented: $isRenaming) {
                TextField("Name", text: $newName)
                Button("Save") { store.rename(document, to: newName) }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .sheet(item: Binding(
                get: { shareItems.map { ShareBox(items: $0) } },
                set: { _ in shareItems = nil }
            )) { box in
                ActivityView(items: box.items)
            }
        }
        .onAppear {
            pages = store.pages(for: document)
        }
    }

    private func shareImages() {
        shareItems = pages
    }

    private func exportPDF() {
        guard purchases.isPro else { showPaywall = true; return }
        let data = PDFBuilder.makePDF(from: pages)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(document.name).pdf")
        try? data.write(to: url)
        shareItems = [url]
    }

    private func copyText() {
        guard purchases.isPro else { showPaywall = true; return }
        isRecognizingText = true
        Task {
            let text = await TextRecognizer.recognizeText(in: pages)
            isRecognizingText = false
            recognizedText = text.isEmpty ? "No text found." : text
        }
    }
}

private struct ShareBox: Identifiable {
    let id = UUID()
    let items: [Any]
}

private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
