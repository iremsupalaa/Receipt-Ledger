import SwiftUI
import Testing
import UIKit
@testable import ReceiptLedger

@MainActor
struct AppearanceTests {
    @Test("Görünüm seçimi doğru temayı verir")
    func colorSchemes() {
        #expect(Appearance.system.colorScheme == nil)
        #expect(Appearance.light.colorScheme == .light)
        #expect(Appearance.dark.colorScheme == .dark)
    }

    @Test("Her görünümün ikonu çalışan iOS sürümünde var", arguments: Appearance.allCases)
    func symbolExists(appearance: Appearance) {
        #expect(UIImage(systemName: appearance.symbolName) != nil)
    }

    @Test("Açılış ekranının rengi projede var")
    func launchColorExists() throws {
        let launchScreen = try #require(Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any])
        let name = try #require(launchScreen["UIColorName"] as? String)
        #expect(UIColor(named: name) != nil)
    }
}
