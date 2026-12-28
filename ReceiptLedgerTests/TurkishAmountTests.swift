import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct TurkishAmountTests {
    @Test("Geçerli tutarları okur", arguments: [
        ("1.234,56", "1234.56"),
        ("1.234.567,89", "1234567.89"),
        ("1234,56", "1234.56"),
        ("12,5", "12.5"),
        ("12.5", "12.5"),
        ("12.50", "12.50"),
        ("1.234", "1234"),
        ("45", "45"),
        ("45,", "45"),
        ("0,05", "0.05"),
        (" 89,90 ", "89.90"),
    ])
    func parsesValid(text: String, expected: String) {
        #expect(TurkishAmount.parse(text) == Decimal(string: expected))
    }

    @Test("Belirsiz veya bozuk tutarları reddeder", arguments: [
        "", " ", ",", ".", ",50", "abc", "12a", "-5", "1,234", "1,234.56", "12,34,56",
        "1234.567", "1.23.456", "12..5", "1234567890", "₺45",
    ])
    func rejectsInvalid(text: String) {
        #expect(TurkishAmount.parse(text) == nil)
    }

    @Test("Düzenleme metni yeniden aynı tutara okunur", arguments: ["0.05", "12.5", "1234.56", "999999999.99"])
    func editingTextRoundTrips(value: String) throws {
        let amount = try #require(Decimal(string: value))
        #expect(TurkishAmount.parse(TurkishAmount.editingText(for: amount)) == amount)
    }

    @Test("Tutarı Türkçe biçimde gösterir")
    func displayText() throws {
        let amount = try #require(Decimal(string: "1234.5"))
        #expect(TurkishAmount.displayText(for: amount) == "₺1.234,50")
    }
}
