import Foundation

/// Reads and writes lira amounts such as "1.234,56".
enum TurkishAmount {
    private static let locale = Locale(identifier: "tr_TR")

    /// A comma is always the decimal separator. A dot groups thousands ("1.234"), or is the decimal
    /// separator when one or two digits follow it ("12.5"), because the decimal pad types a dot in some regions.
    /// Returns `nil` for anything ambiguous or malformed.
    static func parse(_ text: String) -> Decimal? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let commaParts = text.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        let whole: String
        let fraction: String

        switch commaParts.count {
        case 1:
            let dotParts = text.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            if dotParts.count == 2, dotParts[1].count <= 2 {
                (whole, fraction) = (dotParts[0], dotParts[1])
            } else {
                guard let ungrouped = removingGrouping(from: text) else { return nil }
                (whole, fraction) = (ungrouped, "")
            }
        case 2:
            guard let ungrouped = removingGrouping(from: commaParts[0]) else { return nil }
            (whole, fraction) = (ungrouped, commaParts[1])
        default:
            return nil
        }

        // Nine digits keeps amounts far below the point where stored decimals lose kuruş.
        guard isDigits(whole), whole.count <= 9, fraction.isEmpty || isDigits(fraction), fraction.count <= 2 else {
            return nil
        }
        return Decimal(string: fraction.isEmpty ? whole : "\(whole).\(fraction)", locale: Locale(identifier: "en_US_POSIX"))
    }

    /// "1234,50": no currency symbol or grouping, ready to edit in a text field.
    static func editingText(for amount: Decimal) -> String {
        amount.formatted(.number.grouping(.never).precision(.fractionLength(2)).locale(locale))
    }

    /// "₺1.234,50"
    static func displayText(for amount: Decimal) -> String {
        amount.formatted(.currency(code: "TRY").locale(locale))
    }

    private static func removingGrouping(from text: String) -> String? {
        let groups = text.split(separator: ".", omittingEmptySubsequences: false)
        guard groups.count > 1 else { return text }
        guard (1...3).contains(groups[0].count), groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        return groups.joined()
    }

    private static func isDigits(_ text: String) -> Bool {
        !text.isEmpty && text.allSatisfy { ("0"..."9").contains($0) }
    }
}
