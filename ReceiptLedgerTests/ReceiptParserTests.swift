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

    @Test("Market fişinin tüm alanlarını okur")
    func readsWholeReceipt() {
        #expect(ReceiptParser.parse(marketReceipt) == ParsedReceipt(
            merchant: "ÖRNEK MARKET A.Ş.",
            date: december27,
            total: Decimal(string: "247.40"),
            vat: Decimal(string: "32.22")
        ))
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

    @Test("Market adından önceki başlıkları atlar")
    func skipsHeadingsBeforeMerchant() {
        let receipt = ReceiptParser.parse(["***", "HOŞ GELDİNİZ", "E-ARŞİV FATURA", " Örnek Kafe ", "TEL: 0212 000 00 00"])
        #expect(receipt.merchant == "Örnek Kafe")
    }

    @Test("OFİS kelimesini FİŞ sanmaz")
    func matchesWholeWordsInMerchant() {
        #expect(ReceiptParser.parse(["ÖRNEK OFİS KIRTASİYE"]).merchant == "ÖRNEK OFİS KIRTASİYE")
    }

    @Test("Market adı yoksa boş bırakır")
    func leavesMissingMerchantEmpty() {
        let receipt = ReceiptParser.parse(["TARİH: 27.12.2026", "EKMEK %1 *15,00", "TOPLAM *15,00"])
        #expect(receipt.merchant == nil)
    }

    @Test("Kısaltılmış TOP ve KDV etiketlerini okur")
    func readsShortLabels() {
        let receipt = ReceiptParser.parse([
            "ÖRNEK BAKKAL", "ÇİÇEK SOKAK NO:3", "TEL:02120000000", "27-12-26 09:16", "FİŞ NO:6",
            "GIDA %10 * 45,00", "KDV *4,09", "TOP *45,00", "NAKİT * 45,00",
        ])
        #expect(receipt == ParsedReceipt(
            merchant: "ÖRNEK BAKKAL", date: december27, total: 45, vat: Decimal(string: "4.09")
        ))
    }

    @Test("TOP ile başlayan ürünü toplam sanmaz")
    func ignoresProductStartingWithTop() {
        #expect(ReceiptParser.parse(["TOP KEK *15,00", "TOPLAM *60,00"]).total == 60)
    }

    @Test("Tek oranın KDV'sini toplam KDV sanmaz")
    func ignoresVATOfSingleRate() {
        let receipt = ReceiptParser.parse(["KDV %10 *4,09", "KDV %20 *10,00", "TOPKDV *14,09"])
        #expect(receipt.vat == Decimal(string: "14.09"))
    }
}
