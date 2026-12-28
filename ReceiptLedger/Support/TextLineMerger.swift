//
//  TextLineMerger.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 28.12.2026.
//

import CoreGraphics

/// A piece of text found in a photo. `box` runs from 0 to 1 in both directions, starting at the top left.
nonisolated struct RecognizedText: Equatable {
    var text: String
    var box: CGRect
}

/// Puts side-by-side pieces back on one line, because "TOPLAM" and "*49,00" are recognized separately.
enum TextLineMerger {
    static func lines(from pieces: [RecognizedText]) -> [String] {
        var rows: [[RecognizedText]] = []
        for piece in pieces.sorted(by: { $0.box.midY < $1.box.midY }) {
            if let first = rows.last?.first, isSameRow(first, piece) {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        return rows.map { row in
            row.sorted { $0.box.minX < $1.box.minX }
                .map(\.text)
                .joined(separator: " ")
        }
    }

    /// Two pieces share a row when their centers are closer than half the height of the shorter one.
    private static func isSameRow(_ a: RecognizedText, _ b: RecognizedText) -> Bool {
        abs(a.box.midY - b.box.midY) < min(a.box.height, b.box.height) / 2
    }
}
