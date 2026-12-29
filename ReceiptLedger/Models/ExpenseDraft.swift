import Foundation

/// Editable form values. Nothing reaches the stored `Expense` until the draft is valid and saved.
struct ExpenseDraft: Equatable {
    var merchant = ""
    var date = Date.now
    var category = ExpenseCategory.groceries
    var totalText = ""
    var vatText = ""

    init() {}

    init(_ expense: Expense) {
        merchant = expense.merchant
        date = expense.date
        category = expense.category
        totalText = TurkishAmount.editingText(for: expense.total)
        vatText = expense.vat.map(TurkishAmount.editingText) ?? ""
    }

    /// Fields the scan couldn't read stay empty, so they have to be filled in before saving.
    init(_ receipt: ParsedReceipt) {
        merchant = receipt.merchant ?? ""
        // The form doesn't accept future dates, so a misread one falls back to today.
        date = min(receipt.date ?? .now, .now)
        totalText = receipt.total.map(TurkishAmount.editingText) ?? ""
        vatText = receipt.vat.map(TurkishAmount.editingText) ?? ""
    }

    enum Problem: Equatable {
        case missingMerchant
        case missingTotal
        case invalidTotal
        case invalidVAT
        case vatNotBelowTotal
    }

    var problems: [Problem] {
        var problems: [Problem] = []
        if trimmedMerchant.isEmpty { problems.append(.missingMerchant) }

        let total = TurkishAmount.parse(totalText)
        if Self.isBlank(totalText) {
            problems.append(.missingTotal)
        } else if total.map({ $0 <= 0 }) ?? true {
            problems.append(.invalidTotal)
        }

        if !Self.isBlank(vatText) {
            if let vat = TurkishAmount.parse(vatText) {
                if let total, total > 0, vat >= total { problems.append(.vatNotBelowTotal) }
            } else {
                problems.append(.invalidVAT)
            }
        }
        return problems
    }

    var isValid: Bool { problems.isEmpty }

    /// Returns `nil` while the draft has problems.
    func makeExpense() -> Expense? {
        guard isValid, let total = TurkishAmount.parse(totalText) else { return nil }
        return Expense(
            merchant: trimmedMerchant,
            date: date,
            total: total,
            vat: TurkishAmount.parse(vatText),
            category: category
        )
    }

    /// Leaves the expense untouched and returns `false` while the draft has problems.
    func apply(to expense: Expense) -> Bool {
        guard isValid, let total = TurkishAmount.parse(totalText) else { return false }
        expense.merchant = trimmedMerchant
        expense.date = date
        expense.total = total
        expense.vat = TurkishAmount.parse(vatText)
        expense.category = category
        return true
    }

    private var trimmedMerchant: String {
        merchant.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isBlank(_ text: String) -> Bool {
        text.allSatisfy(\.isWhitespace)
    }
}
