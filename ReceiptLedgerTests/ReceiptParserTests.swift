//
//  ReceiptParserTests.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 28.12.2026.
//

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
}
