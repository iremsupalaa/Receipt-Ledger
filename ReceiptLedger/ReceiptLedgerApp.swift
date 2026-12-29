import SwiftData
import SwiftUI

@main
struct ReceiptLedgerApp: App {
    var body: some Scene {
        WindowGroup {
            ExpenseListView()
        }
        .modelContainer(for: Expense.self)
    }
}

