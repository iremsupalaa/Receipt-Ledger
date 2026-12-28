import Foundation
import Testing
@testable import ReceiptLedger

struct ReceiptLedgerTests {
    @Test("Uygulama ana ekranda Türkçe adıyla görünür")
    func displayName() {
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        #expect(name == "Fiş Defteri")
    }
}
