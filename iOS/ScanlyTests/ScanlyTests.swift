import XCTest
@testable import Scanly

final class ScanlyTests: XCTestCase {
    @MainActor
    func testAddAndDeleteDocument() {
        let store = DocumentStore()
        let before = store.documents.count
        let image = UIImage(systemName: "doc")!
        let doc = store.addDocument(pages: [image])
        XCTAssertEqual(store.documents.count, before + 1)
        XCTAssertEqual(doc.pageCount, 1)
        store.delete(doc)
        XCTAssertEqual(store.documents.count, before)
    }

    @MainActor
    func testRename() {
        let store = DocumentStore()
        let image = UIImage(systemName: "doc")!
        let doc = store.addDocument(pages: [image])
        store.rename(doc, to: "My Receipt")
        XCTAssertEqual(store.documents.first(where: { $0.id == doc.id })?.name, "My Receipt")
        store.delete(doc)
    }

    func testPDFBuilderProducesData() {
        let image = UIImage(systemName: "doc")!
        let data = PDFBuilder.makePDF(from: [image])
        XCTAssertFalse(data.isEmpty)
    }
}
