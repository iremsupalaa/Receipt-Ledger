import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct ExpenseDraftTests {
    private func draft(merchant: String = "Bakkal", total: String = "120,00", vat: String = "") -> ExpenseDraft {
        var draft = ExpenseDraft()
        draft.merchant = merchant
        draft.totalText = total
        draft.vatText = vat
        return draft
    }

    @Test("Boş taslak kaydedilemez")
    func emptyDraft() {
        #expect(ExpenseDraft().problems == [.missingMerchant, .missingTotal])
        #expect(ExpenseDraft().makeExpense() == nil)
    }

    @Test("Hatalı alanları bildirir")
    func reportsProblems() {
        #expect(draft(merchant: "  ").problems == [.missingMerchant])
        #expect(draft(total: "0").problems == [.invalidTotal])
        #expect(draft(total: "abc").problems == [.invalidTotal])
        #expect(draft(vat: "abc").problems == [.invalidVAT])
        #expect(draft(vat: "120").problems == [.vatNotBelowTotal])
    }

    @Test("Geçerli taslaktan harcama oluşturur")
    func makesExpense() throws {
        let expense = try #require(draft(merchant: " Bakkal ", total: "1.234,56", vat: "11,22").makeExpense())
        #expect(expense.merchant == "Bakkal")
        #expect(expense.total == Decimal(string: "1234.56"))
        #expect(expense.vat == Decimal(string: "11.22"))
    }

    @Test("KDV boş bırakılabilir")
    func vatIsOptional() throws {
        let expense = try #require(draft().makeExpense())
        #expect(expense.vat == nil)
    }

    @Test("Hatalı düzenleme kayıtlı harcamayı değiştirmez")
    func invalidEditLeavesExpenseUntouched() {
        let expense = Expense(merchant: "Bakkal", date: .now, total: 50, category: .groceries)
        var edited = ExpenseDraft(expense)
        edited.merchant = "Kafe"
        edited.totalText = ""
        #expect(edited.apply(to: expense) == false)
        #expect(expense.merchant == "Bakkal")
        #expect(expense.total == 50)
    }

    @Test("Düzenleme tüm alanları günceller")
    func validEditUpdatesExpense() {
        let expense = Expense(merchant: "Bakkal", date: .now, total: 50, vat: 5, category: .groceries)
        let newDate = Date(timeIntervalSince1970: 1_750_000_000)
        var edited = ExpenseDraft(expense)
        edited.merchant = "Kafe"
        edited.date = newDate
        edited.totalText = "75,25"
        edited.vatText = ""
        edited.category = .dining
        #expect(edited.apply(to: expense))
        #expect(expense.merchant == "Kafe")
        #expect(expense.date == newDate)
        #expect(expense.total == Decimal(string: "75.25"))
        #expect(expense.vat == nil)
        #expect(expense.category == .dining)
    }

    @Test("Okunan fiş taslağı doldurur")
    func fillsFromReceipt() {
        let date = Date(timeIntervalSince1970: 1_750_000_000)
        let draft = ExpenseDraft(ParsedReceipt(
            merchant: "Kafe", date: date, total: Decimal(string: "1234.5"), vat: 10
        ))
        #expect(draft.merchant == "Kafe")
        #expect(draft.date == date)
        #expect(draft.totalText == "1234,50")
        #expect(draft.vatText == "10,00")
        #expect(draft.isValid)
    }

    @Test("Okunamayan toplam doldurulmadan kaydedilemez")
    func unreadTotalBlocksSaving() {
        #expect(ExpenseDraft(ParsedReceipt(merchant: "Kafe")).problems == [.missingTotal])
    }

    @Test("Gelecekteki tarih yerine bugünü kullanır")
    func replacesFutureDate() {
        #expect(ExpenseDraft(ParsedReceipt(date: .distantFuture)).date <= .now)
    }

    @Test("Yalnızca okunamayan alanları işaretler")
    func marksUnreadFields() {
        #expect(ExpenseDraft(ParsedReceipt(merchant: "Kafe", total: 50)).unreadFields == [.date, .vat])
        #expect(ExpenseDraft(ParsedReceipt(date: .distantFuture, total: 50, vat: 5)).unreadFields == [.merchant, .date])
        #expect(ExpenseDraft().unreadFields.isEmpty)
    }

    @Test("Alan değişince işareti kalkar")
    func editingClearsMark() {
        var draft = ExpenseDraft(ParsedReceipt())
        draft.merchant = "Kafe"
        draft.totalText = "50"
        #expect(draft.unreadFields == [.date, .vat])
        draft.date = .distantPast
        draft.vatText = "5"
        #expect(draft.unreadFields.isEmpty)
    }

    @Test("Aynı değer yeniden yazılınca işaret kalır")
    func sameValueKeepsMark() {
        var draft = ExpenseDraft(ParsedReceipt())
        draft.totalText = ""
        #expect(draft.unreadFields.contains(.total))
    }
    
    @Test("Önerilen kategori ada göre değişir")
    func followsSuggestions() {
        var draft = ExpenseDraft()
        draft.suggest(.health)
        #expect(draft.category == .health)
        draft.suggest(.fuel)
        #expect(draft.category == .fuel)
        draft.suggest(nil)
        #expect(draft.category == .groceries)
    }

    @Test("Öneri, seçilmiş kategoriyi değiştirmez")
    func keepsChosenCategory() {
        var new = ExpenseDraft()
        new.category = .clothing
        new.suggest(.health)
        #expect(new.category == .clothing)

        var edited = ExpenseDraft(Expense(merchant: "Bakkal", date: .now, total: 10, category: .bills))
        edited.suggest(.groceries)
        #expect(edited.category == .bills)
    }
}
