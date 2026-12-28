import SwiftUI

struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.symbolName)
                .foregroundStyle(.tint)
                .frame(width: 28)
                .accessibilityLabel(expense.category.title)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.merchant)
                Text(expense.date, format: .dateTime.day().month(.wide).year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(TurkishAmount.displayText(for: expense.total))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
