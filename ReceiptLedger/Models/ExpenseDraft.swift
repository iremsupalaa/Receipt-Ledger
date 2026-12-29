import Foundation

/// Editable form values. Nothing reaches the stored `Expense` until the draft is valid and saved.
struct ExpenseDraft: Equatable {
    enum Field {
        case merchant, date, total, vat
    }

    var merchant = "" { didSet { markRead(.merchant, if: merchant != oldValue) } }
    var date = Date.now { didSet { markRead(.date, if: date != oldValue) } }
    var category = Self.defaultCategory { didSet { isCategoryChosen = true } }
    var totalText = "" { didSet { markRead(.total, if: totalText != oldValue) } }
    var vatText = "" { didSet { markRead(.vat, if: vatText != oldValue) } }

    /// Fields the scan couldn't read. A field leaves the set as soon as its value is changed.
    private(set) var unreadFields: Set<Field> = []

    private static let defaultCategory = ExpenseCategory.groceries
    /// Once the user has picked a category, suggestions no longer change it.
    private var isCategoryChosen = false

    init() {}

    init(_ expense: Expense) {
        isCategoryChosen = true
        merchant = expense.merchant
        date = expense.date
        category = expense.category
        totalText = TurkishAmount.editingText(for: expense.total)
        vatText = expense.vat.map(TurkishAmount.editingText) ?? ""
    }

    /// Fields the scan couldn't read stay empty, so they have to be filled in before saving.
    init(_ receipt: ParsedReceipt) {
        if let merchant = receipt.merchant {
            self.merchant = merchant
        } else {
            unreadFields.insert(.merchant)
        }
        // A future date must be a misread one. The form shows today instead.
        if let date = receipt.date, date <= .now {
            self.date = date
        } else {
            unreadFields.insert(.date)
        }
        if let total = receipt.total {
            totalText = TurkishAmount.editingText(for: total)
        } else {
            unreadFields.insert(.total)
        }
        if let vat = receipt.vat {
            vatText = TurkishAmount.editingText(for: vat)
        } else {
            unreadFields.insert(.vat)
        }
    }
    /// Goes back to the default category when there is nothing to suggest.
    mutating func suggest(_ suggestion: ExpenseCategory?) {
        guard !isCategoryChosen else { return }
        category = suggestion ?? Self.defaultCategory
        isCategoryChosen = false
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

    private mutating func markRead(_ field: Field, if changed: Bool) {
        if changed { unreadFields.remove(field) }
    }

    private var trimmedMerchant: String {
        merchant.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isBlank(_ text: String) -> Bool {
        text.allSatisfy(\.isWhitespace)
    }
}
