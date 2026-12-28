import Foundation
import CoreGraphics
import Testing
@testable import ReceiptLedger

@MainActor
struct TextLineMergerTests {
    private func piece(_ text: String, x: Double, y: Double) -> RecognizedText {
        RecognizedText(text: text, box: CGRect(x: x, y: y, width: 0.2, height: 0.02))
    }

    @Test("Aynı hizadaki etiketle tutarı birleştirir")
    func mergesLabelAndAmount() {
        let lines = TextLineMerger.lines(from: [
            piece("*49,00", x: 0.7, y: 0.502),
            piece("TOPLAM", x: 0.1, y: 0.5),
        ])
        #expect(lines == ["TOPLAM *49,00"])
    }

    @Test("Alt alta duran satırları ayrı tutar")
    func keepsNeighboringRowsApart() {
        let lines = TextLineMerger.lines(from: [
            piece("TOPLAM", x: 0.1, y: 0.525),
            piece("*4,62", x: 0.7, y: 0.5),
            piece("*49,00", x: 0.7, y: 0.525),
            piece("TOPKDV", x: 0.1, y: 0.5),
        ])
        #expect(lines == ["TOPKDV *4,62", "TOPLAM *49,00"])
    }

    @Test("Metin yoksa boş liste döner")
    func returnsNothingForNoText() {
        #expect(TextLineMerger.lines(from: []).isEmpty)
    }

    @Test("Birleşen satırlardan fiş okunur")
    func feedsReceiptParser() {
        let receipt = ReceiptParser.parse(TextLineMerger.lines(from: [
            piece("ÖRNEK KAFE", x: 0.3, y: 0.1),
            piece("TOPKDV", x: 0.1, y: 0.5),
            piece("TOPLAM", x: 0.1, y: 0.525),
            piece("*10,00", x: 0.7, y: 0.501),
            piece("*110,00", x: 0.7, y: 0.526),
        ]))
        #expect(receipt == ParsedReceipt(merchant: "ÖRNEK KAFE", total: 110, vat: 10))
    }
}
