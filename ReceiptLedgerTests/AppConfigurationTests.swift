import Foundation
import Testing
import UIKit
@testable import ReceiptLedger

@MainActor
struct AppConfigurationTests {
    @Test("Uygulama ana ekranda Türkçe adıyla görünür")
    func displayName() {
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        #expect(name == "Fiş Defteri")
    }

    @Test("Her kategorinin ikonu çalışan iOS sürümünde var", arguments: ExpenseCategory.allCases)
    func categorySymbolExists(category: ExpenseCategory) {
        #expect(UIImage(systemName: category.symbolName) != nil)
    }
}
