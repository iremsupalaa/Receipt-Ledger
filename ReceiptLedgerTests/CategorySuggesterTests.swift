//
//  CategorySuggesterTests.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import Foundation
import Testing
@testable import ReceiptLedger

@MainActor
struct CategorySuggesterTests {
    private func expense(_ merchant: String, _ category: ExpenseCategory, createdAt: TimeInterval = 0) -> Expense {
        Expense(
            merchant: merchant,
            date: .now,
            total: 10,
            category: category,
            createdAt: Date(timeIntervalSinceReferenceDate: createdAt)
        )
    }

    @Test("İşletme adındaki kelimeden kategori bulur", arguments: [
        ("MİGROS TİCARET A.Ş.", ExpenseCategory.groceries),
        ("MIGROS", .groceries),
        ("ŞOK MARKETLER", .groceries),
        ("A-101", .groceries),
        ("Shell Market", .fuel),
        ("Yıldız Eczanesi", .health),
        ("KÖŞE DÖNER", .dining),
        ("Merkez Taksi", .transport),
        ("LC Waikiki", .clothing),
        ("Türk Telekom", .bills),
        ("Şehir Tiyatroları", .entertainment),
    ])
    func findsKeyword(merchant: String, expected: ExpenseCategory) {
        #expect(CategorySuggester.category(for: merchant, history: []) == expected)
    }

    @Test("Tanımadığı işletme için öneride bulunmaz", arguments: ["", " . ", "Yılmaz Ltd.", "Bimeks", "Sokak Sanat"])
    func unknownMerchant(merchant: String) {
        #expect(CategorySuggester.category(for: merchant, history: []) == nil)
    }

    @Test("Önceki seçim kelimeden önce gelir")
    func historyBeatsKeyword() {
        let history = [expense("MİGROS A.Ş.", .dining), expense("Yılmaz Ltd.", .clothing)]
        #expect(CategorySuggester.category(for: "Migros a.ş", history: history) == .dining)
        #expect(CategorySuggester.category(for: "YILMAZ LTD", history: history) == .clothing)
        #expect(CategorySuggester.category(for: "Migros", history: history) == .groceries)
    }

    @Test("En son eklenen harcamanın kategorisini kullanır")
    func latestChoiceWins() {
        let history = [
            expense("Yılmaz", .bills, createdAt: 1),
            expense("Yılmaz", .health, createdAt: 3),
            expense("Yılmaz", .fuel, createdAt: 2),
        ]
        #expect(CategorySuggester.category(for: "Yılmaz", history: history) == .health)
    }
}
