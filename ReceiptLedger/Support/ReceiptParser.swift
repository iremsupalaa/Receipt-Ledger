import Foundation

enum ReceiptParser {
    private static let locale = Locale(identifier: "tr_TR")

    static func parse(_ lines: [String]) -> ParsedReceipt {
        let lines = lines.map { $0.uppercased(with: locale) }
        return ParsedReceipt(
            date: findDate(in: lines),
            total: findTotal(in: lines)
        )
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
