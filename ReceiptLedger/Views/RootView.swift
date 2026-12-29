import SwiftData
import SwiftUI

/// The two tabs, with the opening animation on top while the app starts.
struct RootView: View {
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.system
    @State private var isOpening = true

    var body: some View {
        ZStack {
            TabView {
                ExpenseListView()
                    .tabItem { Label("Harcamalar", systemImage: "list.bullet") }
                SummaryView()
                    .tabItem { Label("Özet", systemImage: "chart.bar") }
            }
            .accessibilityHidden(isOpening)

            if isOpening {
                SplashView {
                    withAnimation(.easeOut(duration: 0.3)) { isOpening = false }
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(appearance.colorScheme)
    }
}

#Preview {
    RootView()
        .modelContainer(for: Expense.self, inMemory: true)
}
