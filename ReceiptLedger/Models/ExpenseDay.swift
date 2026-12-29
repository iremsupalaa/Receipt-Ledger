import Foundation

/// The expenses of one day, as shown together in the list.
struct ExpenseDay: Identifiable {
    /// First moment of the day.
    let day: Date
    let expenses: [Expense]

    var id: Date { day }
    var total: Decimal { expenses.reduce(0) { $0 + $1.total } }

    /// Newest day first. Expenses keep their order within a day.
    static func grouped(_ expenses: [Expense], calendar: Calendar = .current) -> [ExpenseDay] {
        Dictionary(grouping: expenses) { calendar.startOfDay(for: $0.date) }
            .map { ExpenseDay(day: $0.key, expenses: $0.value) }
            .sorted { $0.day > $1.day }
    }
}
