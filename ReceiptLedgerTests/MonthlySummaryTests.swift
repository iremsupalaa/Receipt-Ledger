//
//  MonthlySummaryTests.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct MonthlySummaryTests {
    private let calendar: Calendar

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        self.calendar = calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) throws -> Date {
        try #require(calendar.date(from: DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute
        )))
    }

    private func expense(
        _ total: Decimal,
        on date: Date,
        vat: Decimal? = nil,
        category: ExpenseCategory = .groceries
    ) -> Expense {
        Expense(merchant: "Bakkal", date: date, total: total, vat: vat, category: category)
    }

    @Test("Yalnızca o ayın harcamalarını toplar")
    func countsOnlyThatMonth() throws {
        let summary = MonthlySummary(monthOf: try date(2026, 12, 15), expenses: [
            expense(1, on: try date(2026, 11, 30, hour: 23, minute: 59)),
            expense(10, on: try date(2026, 12, 1, hour: 0), vat: 2),
            expense(20, on: try date(2026, 12, 31, hour: 23, minute: 59)),
            expense(100, on: try date(2027, 1, 1, hour: 0)),
            expense(1000, on: try date(2025, 12, 15)),
        ], calendar: calendar)
        #expect(summary.total == 30)
        #expect(summary.vat == 2)
    }

    @Test("Kategorileri çok harcanandan aza sıralar")
    func sortsCategories() throws {
        let day = try date(2026, 12, 15)
        let summary = MonthlySummary(monthOf: day, expenses: [
            expense(40, on: day, category: .groceries),
            expense(90, on: day, category: .fuel),
            expense(35, on: day, category: .groceries),
            expense(75, on: day, category: .dining),
        ], calendar: calendar)
        #expect(summary.categories == [
            .init(category: .fuel, total: 90),
            .init(category: .dining, total: 75),
            .init(category: .groceries, total: 75),
        ])
    }

    @Test("Harcama olmayan ayın özeti boştur")
    func emptyMonth() throws {
        let summary = MonthlySummary(monthOf: try date(2026, 12, 15), expenses: [], calendar: calendar)
        #expect(summary.total == 0)
        #expect(summary.vat == 0)
        #expect(summary.categories.isEmpty)
    }

    @Test("Son ayları boş olanlarla birlikte eskiden yeniye verir")
    func listsRecentMonths() throws {
        let totals = MonthlySummary.monthTotals(last: 3, endingAt: try date(2027, 1, 31), expenses: [
            expense(5, on: try date(2026, 10, 31)),
            expense(10, on: try date(2026, 11, 1)),
            expense(30, on: try date(2027, 1, 2)),
        ], calendar: calendar)
        #expect(totals == [
            .init(month: try date(2026, 11, 1, hour: 0), total: 10),
            .init(month: try date(2026, 12, 1, hour: 0), total: 0),
            .init(month: try date(2027, 1, 1, hour: 0), total: 30),
        ])
    }
}
