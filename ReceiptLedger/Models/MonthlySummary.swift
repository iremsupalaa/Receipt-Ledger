import Foundation

/// What was spent in one calendar month, in total and per category.
struct MonthlySummary: Equatable {
    struct CategoryTotal: Equatable, Identifiable {
        let category: ExpenseCategory
        let total: Decimal

        var id: ExpenseCategory { category }
    }

    struct MonthTotal: Equatable, Identifiable {
        /// First moment of the month.
        let month: Date
        let total: Decimal

        var id: Date { month }
    }

    let total: Decimal
    /// Only counts receipts that show their VAT.
    let vat: Decimal
    /// Largest first. Categories without spending are left out.
    let categories: [CategoryTotal]

    /// `date` can be any moment in the month.
    init(monthOf date: Date, expenses: [Expense], calendar: Calendar = .current) {
        let expenses = expenses.filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
        total = expenses.reduce(0) { $0 + $1.total }
        vat = expenses.reduce(0) { $0 + ($1.vat ?? 0) }
        categories = Dictionary(grouping: expenses, by: \.category)
            .map { category, expenses in
                CategoryTotal(category: category, total: expenses.reduce(0) { $0 + $1.total })
            }
            .sorted { a, b in
                // Equal totals need a fixed order, or the rows would swap places at random.
                a.total == b.total ? a.category.rawValue < b.category.rawValue : a.total > b.total
            }
    }

    /// Totals of the last `count` months, oldest first. Months without spending are included as zero.
    static func monthTotals(
        last count: Int,
        endingAt date: Date,
        expenses: [Expense],
        calendar: Calendar = .current
    ) -> [MonthTotal] {
        guard let lastMonth = calendar.dateInterval(of: .month, for: date)?.start else { return [] }
        return (0..<count).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: lastMonth) else { return nil }
            let summary = MonthlySummary(monthOf: month, expenses: expenses, calendar: calendar)
            return MonthTotal(month: month, total: summary.total)
        }
    }
}
