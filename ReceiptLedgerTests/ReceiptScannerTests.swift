import Foundation
import Testing
import UIKit
@testable import ReceiptLedger

@MainActor
struct ReceiptScannerTests {
    /// Draws each row like a printed receipt: the label on the left, the amount on the right.
    private func receiptImage(_ rows: [(label: String, amount: String)]) throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let size = CGSize(width: 400, height: 60 + rows.count * 30)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let style: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 18)]
            for (index, row) in rows.enumerated() {
                let y = 30 + CGFloat(index) * 30
                row.label.draw(at: CGPoint(x: 30, y: y), withAttributes: style)
                row.amount.draw(at: CGPoint(x: 290, y: y), withAttributes: style)
            }
        }
        return try #require(image.cgImage)
    }

    @Test("Fiş resminden tarihi, toplamı ve KDV'yi okur")
    func scansReceiptImage() async throws {
        let image = try receiptImage([
            ("ORNEK MARKET", ""),
            ("27.12.2026", "18:42"),
            ("EKMEK", "*57,50"),
            ("DETERJAN", "*189,90"),
            ("TOPKDV", "*32,22"),
            ("TOPLAM", "*247,40"),
        ])
        let receipt = try await ReceiptScanner.scan(image)
        #expect(receipt == ParsedReceipt(
            merchant: "ORNEK MARKET",
            date: DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 27).date,
            total: Decimal(string: "247.40"),
            vat: Decimal(string: "32.22")
        ))
    }

    @Test("Ters çekilmiş fotoğrafı düzeltip okur")
    func scansUpsideDownPhoto() async throws {
        let upright = UIImage(cgImage: try receiptImage([("TOPKDV", "*32,22"), ("TOPLAM", "*247,40")]))
        let turned = UIGraphicsImageRenderer(size: upright.size).image { context in
            context.cgContext.translateBy(x: upright.size.width, y: upright.size.height)
            context.cgContext.rotate(by: .pi)
            upright.draw(at: .zero)
        }
        let pixels = try #require(turned.cgImage)
        let photo = try #require(UIImage(cgImage: pixels, scale: 1, orientation: .down).jpegData(compressionQuality: 0.9))

        let receipt = try await ReceiptScanner.scan(photo)
        #expect(receipt.total == Decimal(string: "247.40"))
        #expect(receipt.vat == Decimal(string: "32.22"))
    }

    @Test("Resim olmayan dosyada hata verir")
    func rejectsInvalidPhoto() async {
        await #expect(throws: CocoaError.self) {
            try await ReceiptScanner.scan(Data("fiş".utf8))
        }
    }

    @Test("Boş resimde hiçbir alan bulmaz")
    func findsNothingInBlankImage() async throws {
        let receipt = try await ReceiptScanner.scan(receiptImage([]))
        #expect(receipt == ParsedReceipt())
    }
}
