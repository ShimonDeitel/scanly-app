import SwiftUI

@main
struct ScanlyApp: App {
    @StateObject private var store = DocumentStore()
    @StateObject private var purchases = PurchaseManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(purchases)
                .task {
                    await purchases.refresh()
                }
        }
    }
}
