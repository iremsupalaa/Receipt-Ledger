import SwiftUI
import Testing
@testable import ReceiptLedger

@MainActor
struct ThemeTests {
    /// SwiftUI resolves colors in the background during animations, which used to crash the app.
    @Test("Renkler arka planda da hesaplanabilir")
    func colorsResolveInBackground() async {
        let ledger = Theme.ledger
        let colors = await Task.detached {
            [ColorScheme.light, .dark].map { scheme in
                var environment = EnvironmentValues()
                environment.colorScheme = scheme
                return ledger.resolve(in: environment)
            }
        }.value
        #expect(colors[0] != colors[1])
    }
}
