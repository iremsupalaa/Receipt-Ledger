import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct ReceiptParserTests {
    private let marketReceipt = [
        "ÖRNEK MARKET A.Ş.",
        "TARİH: 27.12.2026 SAAT: 18:42",
        "FİŞ NO: 0042",
        "EKMEK %1 *15,00",
        "SÜT 1L %1 *42,50",
        "DETERJAN %20 *189,90",
        "TOPKDV *32,22",
        "TOPLAM *247,40",
        "KREDİ KARTI *247,40",
    ]

    private let december27 = DateComponents(
        calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 27
    ).date

    @Test("Market fişinden toplamı bulur")
    func findsTotal() {
        let receipt = ReceiptParser.parse(marketReceipt)
        #expect(receipt.total == Decimal(string: "247.40"))
    }

    @Test("TOPLAM KDV satırını toplam sanmaz")
    func ignoresVATTotalLine() {
        let receipt = ReceiptParser.parse(["TOPLAM KDV *32,22", "TOPLAM *247,40"])
        #expect(receipt.total == Decimal(string: "247.40"))
    }

    @Test("Tarihi farklı yazımlarla okur", arguments: [
        "TARİH: 27.12.2026 SAAT: 18:42",
        "27/12/2026 18:42",
        "TARİH:27-12-26",
    ])
    func findsDate(line: String) {
        #expect(ReceiptParser.parse([line]).date == december27)
    }

    @Test("Takvimde olmayan tarihi atlar")
    func skipsImpossibleDate() {
        let receipt = ReceiptParser.parse(["TARİH: 31.02.2026", "27.12.2026 18:42"])
        #expect(receipt.date == december27)
    }

    @Test("Tarih yoksa boş bırakır")
    func leavesMissingDateEmpty() {
        #expect(ReceiptParser.parse(["FİŞ NO: 0042", "TOPLAM *1.247,40"]).date == nil)
    }

    @Test("KDV toplamını farklı yazımlarla okur", arguments: [
        "TOPKDV *32,22",
        "TOPLAM KDV *32,22",
        "KDV TOPLAM ₺32,22",
        "Top. Kdv 32,22",
    ])
    func findsVAT(line: String) {
        #expect(ReceiptParser.parse([line]).vat == Decimal(string: "32.22"))
    }

    @Test("KDV dahil toplamı KDV sanmaz", arguments: [
        "KDV DAHİL TOPLAM *247,40",
        "TOPLAM (KDV DAHIL) *247,40",
    ])
    func separatesTotalIncludingVAT(line: String) {
        let receipt = ReceiptParser.parse(["KDV HARİÇ TOPLAM *215,18", line, "TOPKDV *32,22"])
        #expect(receipt.total == Decimal(string: "247.40"))
        #expect(receipt.vat == Decimal(string: "32.22"))
    }

    @Test("KDV yoksa boş bırakır")
    func leavesMissingVATEmpty() {
        let receipt = ReceiptParser.parse(["TOPLAM *50,00"])
        #expect(receipt.total == 50)
        #expect(receipt.vat == nil)
    }
}
