import Foundation

enum ReceiptParser {
    private static let locale = Locale(identifier: "tr_TR")

    /// Words found in receipt headings and details, never in the line that names the merchant.
    private static let nonMerchantWords: Set<String> = [
        "GELDINIZ", "HOSGELDINIZ", "TARIH", "SAAT", "FIS", "FISI", "FATURA",
        "VERGI", "VKN", "TCKN", "MERSIS", "TEL",
    ]

    static func parse(_ lines: [String]) -> ParsedReceipt {
        let normalizedLines = lines.map(normalized)
        return ParsedReceipt(
            merchant: findMerchant(in: lines),
            date: findDate(in: normalizedLines),
            total: findTotal(in: normalizedLines),
            vat: findVAT(in: normalizedLines)
        )
    }

    /// "Kdv Dahil" and "KDV DAHİL" both become "KDV DAHIL", because many receipts print without Turkish letters.
    private static func normalized(_ line: String) -> String {
        line.uppercased(with: locale).folding(options: .diacriticInsensitive, locale: locale)
    }

    /// The first line near the top that looks like a name, spelled as it is printed.
    private static func findMerchant(in lines: [String]) -> String? {
        lines.prefix(5)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first(where: isMerchantLine)
    }

    private static func isMerchantLine(_ line: String) -> Bool {
        let text = normalized(line)
        let words = text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let hasPrice = text.contains(/\d,\d{2}/)
        return text.filter(\.isLetter).count >= 3 && !hasPrice && nonMerchantWords.isDisjoint(with: words)
    }

    /// The first real date on the receipt, such as 27.12.2026, 27/12/2026 or 27-12-26.
    private static func findDate(in lines: [String]) -> Date? {
        for line in lines {
            guard let match = line.firstMatch(of: /\b(\d{2})[.\/\-](\d{2})[.\/\-](\d{4}|\d{2})(?!\d)/),
                  let day = Int(match.1), let month = Int(match.2), let year = Int(match.3)
            else { continue }

            let components = DateComponents(
                calendar: Calendar(identifier: .gregorian),
                year: year < 100 ? 2000 + year : year,
                month: month,
                day: day
            )
            if components.isValidDate { return components.date }
        }
        return nil
    }

    private static func findTotal(in lines: [String]) -> Decimal? {
        for line in lines where isTotalLine(line) {
            if let amount = lastAmount(in: line) { return amount }
        }
        return nil
    }

    private static func findVAT(in lines: [String]) -> Decimal? {
        for line in lines where isVATLine(line) {
            if let amount = lastAmount(in: line) { return amount }
        }
        return nil
    }

    /// "TOPLAM" or "KDV DAHIL TOPLAM", but not "ARA TOPLAM" or "TOPLAM KDV".
    private static func isTotalLine(_ line: String) -> Bool {
        if line.contains("KDV") {
            return line.contains("TOPLAM") && line.contains("DAHIL")
        }
        return line.hasPrefix("TOPLAM")
    }

    /// "TOPKDV", "TOPLAM KDV" or "KDV TOPLAM", but not a total that includes or excludes VAT.
    private static func isVATLine(_ line: String) -> Bool {
        line.contains("KDV") && line.contains("TOP") && !line.contains("DAHIL") && !line.contains("HARIC")
    }

    /// "TOPLAM *247,40" -> 247.40
    private static func lastAmount(in line: String) -> Decimal? {
        guard let word = line.split(separator: " ").last else { return nil }
        return TurkishAmount.parse(word.trimmingCharacters(in: CharacterSet(charactersIn: "*₺")))
    }
}
