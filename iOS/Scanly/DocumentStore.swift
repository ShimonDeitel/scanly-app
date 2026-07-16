import SwiftUI
import PDFKit
import VisionKit
import Vision

struct ScannedDocument: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var createdAt: Date
    var pageCount: Int

    var folderURL: URL {
        DocumentStore.documentsRoot.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    func pageURL(_ index: Int) -> URL {
        folderURL.appendingPathComponent("page-\(index).jpg")
    }
}

@MainActor
final class DocumentStore: ObservableObject {
    @Published private(set) var documents: [ScannedDocument] = []

    static let documentsRoot: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ScannedDocs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private static let indexURL = documentsRoot.appendingPathComponent("index.json")

    init() {
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: Self.indexURL),
              let decoded = try? JSONDecoder().decode([ScannedDocument].self, from: data) else {
            documents = []
            return
        }
        documents = decoded.sorted { $0.createdAt > $1.createdAt }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(documents) else { return }
        try? data.write(to: Self.indexURL, options: .atomic)
    }

    @discardableResult
    func addDocument(pages: [UIImage]) -> ScannedDocument {
        let doc = ScannedDocument(id: UUID(), name: defaultName(), createdAt: Date(), pageCount: pages.count)
        try? FileManager.default.createDirectory(at: doc.folderURL, withIntermediateDirectories: true)
        for (index, image) in pages.enumerated() {
            if let jpeg = image.jpegData(compressionQuality: 0.85) {
                try? jpeg.write(to: doc.pageURL(index))
            }
        }
        documents.insert(doc, at: 0)
        persist()
        return doc
    }

    func rename(_ doc: ScannedDocument, to newName: String) {
        guard let idx = documents.firstIndex(of: doc) else { return }
        documents[idx].name = newName
        persist()
    }

    func delete(_ doc: ScannedDocument) {
        try? FileManager.default.removeItem(at: doc.folderURL)
        documents.removeAll { $0.id == doc.id }
        persist()
    }

    func pages(for doc: ScannedDocument) -> [UIImage] {
        (0..<doc.pageCount).compactMap { index in
            guard let data = try? Data(contentsOf: doc.pageURL(index)) else { return nil }
            return UIImage(data: data)
        }
    }

    private func defaultName() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return "Scan \(formatter.string(from: Date()))"
    }
}

enum PDFBuilder {
    static func makePDF(from images: [UIImage]) -> Data {
        let pdfMetaData = [kCGPDFContextCreator: "Scanly"]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 612, height: 792), format: format)
        return renderer.pdfData { context in
            for image in images {
                context.beginPage()
                let pageBounds = context.pdfContextBounds
                let aspect = image.size.width / image.size.height
                var drawRect = pageBounds.insetBy(dx: 24, dy: 24)
                if drawRect.width / drawRect.height > aspect {
                    let newWidth = drawRect.height * aspect
                    drawRect = CGRect(x: drawRect.midX - newWidth / 2, y: drawRect.minY, width: newWidth, height: drawRect.height)
                } else {
                    let newHeight = drawRect.width / aspect
                    drawRect = CGRect(x: drawRect.minX, y: drawRect.midY - newHeight / 2, width: drawRect.width, height: newHeight)
                }
                image.draw(in: drawRect)
            }
        }
    }
}

enum TextRecognizer {
    static func recognizeText(in images: [UIImage]) async -> String {
        var fullText = ""
        for image in images {
            guard let cgImage = image.cgImage else { continue }
            let text = await withCheckedContinuation { (continuation: CheckedContinuation<String, Never>) in
                let request = VNRecognizeTextRequest { request, _ in
                    let observations = request.results as? [VNRecognizedTextObservation] ?? []
                    let strings = observations.compactMap { $0.topCandidates(1).first?.string }
                    continuation.resume(returning: strings.joined(separator: "\n"))
                }
                request.recognitionLevel = .accurate
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try? handler.perform([request])
            }
            fullText += text + "\n\n"
        }
        return fullText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
