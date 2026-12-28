//
//  ReceiptParser.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 28.12.2026.
//

import Foundation

enum ReceiptParser {
    private static let locale = Locale(identifier: "tr_TR")

    static func parse(_ lines: [String]) -> ParsedReceipt {
        let lines = lines.map { $0.uppercased(with: locale) }
        return ParsedReceipt(total: findTotal(in: lines))
    }

    private static func findTotal(in lines: [String]) -> Decimal? {
        for line in lines where line.hasPrefix("TOPLAM") && !line.contains("KDV") {
            if let amount = lastAmount(in: line) { return amount }
        }
        return nil
    }

    /// "TOPLAM *247,40" -> 247.40
    private static func lastAmount(in line: String) -> Decimal? {
        guard let word = line.split(separator: " ").last else { return nil }
        return TurkishAmount.parse(word.trimmingCharacters(in: CharacterSet(charactersIn: "*₺")))
    }
}
