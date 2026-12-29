import SwiftData
import SwiftUI

@main
struct ReceiptLedgerApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                ExpenseListView()
                    .tabItem { Label("Harcamalar", systemImage: "list.bullet") }
                SummaryView()
                    .tabItem { Label("Özet", systemImage: "chart.bar") }
            }
        }
        .modelContainer(for: Expense.self)
    }
}
