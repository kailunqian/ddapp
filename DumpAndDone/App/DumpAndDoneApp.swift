import SwiftUI
import StoreKit

@main
struct DumpAndDoneApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var storeVM = StoreViewModel()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(appState)
                .environmentObject(storeVM)
                .task {
                    await storeVM.loadProducts()
                }
        }
    }
}
