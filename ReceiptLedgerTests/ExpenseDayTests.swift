import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct ExpenseDayTests {
    private let calendar: Calendar

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        self.calendar = calendar
    }

    private func expense(_ merchant: String, _ total: Decimal, day: Int, hour: Int) throws -> Expense {
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
        return Expense(merchant: merchant, date: date, total: total, category: .other)
    }

    @Test("Harcamaları güne göre toplar, en yeni gün başta")
    func groupsByDay() throws {
        let days = ExpenseDay.grouped([
            try expense("A", 10, day: 28, hour: 23),
            try expense("B", 5, day: 29, hour: 0),
            try expense("C", 2.5, day: 28, hour: 1),
        ], calendar: calendar)

        #expect(days.map { calendar.component(.day, from: $0.day) } == [29, 28])
        #expect(days.map(\.total) == [5, 12.5])
        #expect(days.last?.expenses.map(\.merchant) == ["A", "C"])
    }

    @Test("Harcama yoksa gün de yok")
    func noExpenses() {
        #expect(ExpenseDay.grouped([], calendar: calendar).isEmpty)
    }
}
