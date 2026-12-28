import Foundation
import SwiftData
import Testing
@testable import ReceiptLedger

@MainActor
struct ExpenseStorageTests {
    @Test("Tutarlar diske kuruşu kuruşuna yazılır ve okunur")
    func amountsSurviveDiskRoundTrip() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let configuration = ModelConfiguration(url: folder.appending(path: "test.store"))

        // Every kuruş from 0,01 to 20,00, plus larger amounts up to the parser's limit.
        let amounts = (1...2000).map { Decimal($0) / 100 }
            + ["1234.56", "98765.43", "1234567.89", "999999999.99"].compactMap { Decimal(string: $0) }

        do {
            let context = ModelContext(try ModelContainer(for: Expense.self, configurations: configuration))
            for (index, amount) in amounts.enumerated() {
                context.insert(Expense(merchant: "\(index)", date: .now, total: amount, vat: amount, category: .fuel))
            }
            try context.save()
        }

        // A new container reads from disk instead of returning the objects still in memory.
        let context = ModelContext(try ModelContainer(for: Expense.self, configurations: configuration))
        let stored = try context.fetch(FetchDescriptor<Expense>())
        #expect(stored.count == amounts.count)
        let wrong = stored.filter { expense in
            guard let index = Int(expense.merchant) else { return true }
            return expense.total != amounts[index] || expense.vat != amounts[index] || expense.category != .fuel
        }
        #expect(wrong.map(\.total) == [])
    }
}
