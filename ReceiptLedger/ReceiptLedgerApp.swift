import SwiftData
import SwiftUI

@main
struct ReceiptLedgerApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: Expense.self)
    }
}
