import Foundation
import SwiftData

@Model
final class Expense {
    var merchant: String
    var date: Date
    var total: Decimal
    /// VAT included in `total`. `nil` when the receipt doesn't show it.
    var vat: Decimal?
    /// Stored as a plain string so predicates can filter on it and an unknown value can't break loading.
    private(set) var categoryRawValue: String
    var createdAt: Date

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }

    init(
        merchant: String,
        date: Date,
        total: Decimal,
        vat: Decimal? = nil,
        category: ExpenseCategory,
        createdAt: Date = .now
    ) {
        self.merchant = merchant
        self.date = date
        self.total = total
        self.vat = vat
        self.categoryRawValue = category.rawValue
        self.createdAt = createdAt
    }
}
