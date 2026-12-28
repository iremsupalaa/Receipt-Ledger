//
//  ParsedReceipt.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 28.12.2026.
//

import Foundation

/// What could be read from a receipt. A field is `nil` when it wasn't found.
struct ParsedReceipt: Equatable {
    var merchant: String?
    var date: Date?
    var total: Decimal?
    var vat: Decimal?
}
