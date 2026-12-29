//
//  CategorySuggester.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import Foundation

/// Guesses a category from the merchant's name, without leaving the device.
enum CategorySuggester {
    /// The category last used for this merchant, or else one that fits a word in the name.
    static func category(for merchant: String, history: [Expense]) -> ExpenseCategory? {
        let name = normalized(merchant)
        guard !name.isEmpty else { return nil }

        let lastExpense = history
            .filter { normalized($0.merchant) == name }
            .max { $0.createdAt < $1.createdAt }
        return lastExpense?.category ?? categoryFromKeywords(in: name)
    }

    /// The first match wins, so "Shell Market" is fuel. Keywords are written the way `normalized` returns them.
    private static let keywords: [(category: ExpenseCategory, words: [String])] = [
        (.fuel, ["petrol", "akaryakit", "opet", "shell", "bp", "aytemiz"]),
        (.health, ["eczane", "hastane", "poliklinik", "optik"]),
        (.dining, [
            "restoran", "restaurant", "lokanta", "cafe", "kafe", "kahve", "kebap", "kebab", "doner", "pide",
            "burger", "pizza", "starbucks",
        ]),
        (.transport, ["taksi", "otopark", "tcdd", "iett"]),
        (.clothing, ["giyim", "ayakkabi", "waikiki", "defacto", "koton", "boyner"]),
        (.bills, ["turkcell", "vodafone", "turk telekom", "enerjisa", "igdas", "iski"]),
        (.entertainment, ["sinema", "tiyatro", "muze"]),
        (.groceries, [
            "market", "migros", "bim", "a101", "a 101", "sok", "carrefour", "bakkal", "manav", "kasap",
        ]),
    ]

    private static func categoryFromKeywords(in name: String) -> ExpenseCategory? {
        keywords.first { entry in
            entry.words.contains { word in
                // Longer keywords also match with an ending, like "eczane" in "eczanesi".
                let isShort = word.count <= 3
                return " \(name) ".contains(isShort ? " \(word) " : " \(word)")
            }
        }?.category
    }

    /// "MİGROS A.Ş." and "Migros A.Ş" both become "migros a s".
    private static func normalized(_ text: String) -> String {
        text.lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "ı", with: "i")
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: " ")
    }
}