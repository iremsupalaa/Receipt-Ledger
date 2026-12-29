import SwiftUI

struct ExpenseRow: View {
    let expense: Expense
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At the largest text sizes the amount moves under the name, so neither gets cut off.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            HStack(spacing: 12) {
                CategoryTile(category: expense.category)
                VStack(alignment: .leading, spacing: 1) {
                    Text(expense.merchant)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.ink)
                    Text(expense.category.title)
                        .font(.subheadline)
                        .foregroundStyle(Theme.fadedInk)
                }
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Text(TurkishAmount.displayText(for: expense.total))
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
        }
        .accessibilityElement(children: .combine)
    }
}
