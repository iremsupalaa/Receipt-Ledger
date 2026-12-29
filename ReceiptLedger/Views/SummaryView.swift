import SwiftData
import SwiftUI

/// One month printed as a receipt, under a chart of the months around it.
struct SummaryView: View {
    @Query private var expenses: [Expense]
    @State private var month = Self.startOfMonth(.now)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let chartLength = 6

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    monthPicker
                    MonthlyChart(months: chartMonths, selection: $month)
                    MonthReceipt(summary: MonthlySummary(monthOf: month, expenses: expenses))
                        // A new month slides out from under the chart, like paper from a register.
                        .id(month)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .asymmetric(insertion: .offset(y: -40).combined(with: .opacity), removal: .opacity)
                        )
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .animation(.snappy, value: month)
            }
            .background(Theme.ledger)
            .navigationTitle("Özet")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ExpenseCategory.self) { category in
                CategoryExpensesView(category: category, month: month)
            }
            .sensoryFeedback(.selection, trigger: month)
        }
    }

    private var monthPicker: some View {
        HStack {
            stepButton("Önceki ay", systemImage: "chevron.left", by: -1)
            Spacer()
            Text(month, format: .dateTime.month(.wide).year())
                .font(.title2.weight(.heavy))
                .fontWidth(.expanded)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            stepButton("Sonraki ay", systemImage: "chevron.right", by: 1)
                .disabled(isCurrentMonth)
                .opacity(isCurrentMonth ? 0.35 : 1)
        }
        .foregroundStyle(.white)
    }

    private var isCurrentMonth: Bool { month >= Self.startOfMonth(.now) }

    private func stepButton(_ title: String, systemImage: String, by value: Int) -> some View {
        Button {
            month = Calendar.current.date(byAdding: .month, value: value, to: month) ?? month
        } label: {
            Image(systemName: systemImage)
                .font(.headline)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.14), in: .circle)
        }
        .accessibilityLabel(title)
    }

    /// Ends at the current month, unless the selected month is too old to fit.
    private var chartMonths: [MonthlySummary.MonthTotal] {
        let current = Self.startOfMonth(.now)
        let age = Calendar.current.dateComponents([.month], from: month, to: current).month ?? 0
        return MonthlySummary.monthTotals(
            last: Self.chartLength,
            endingAt: age < Self.chartLength ? current : month,
            expenses: expenses
        )
    }

    private static func startOfMonth(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }
}

private struct MonthReceipt: View {
    let summary: MonthlySummary

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Toplam")
                    .font(.headline)
                Text(TurkishAmount.displayText(for: summary.total))
                    .font(.largeTitle.weight(.heavy))
                    .fontWidth(.expanded)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(summary.total > 0 ? Theme.onMarker : Theme.ink)
                    .padding(.horizontal, 8)
                    .background {
                        // Drawn over the total like a highlighter pen.
                        if summary.total > 0 {
                            Theme.marker
                                .clipShape(.rect(cornerRadius: 3))
                                .rotationEffect(.degrees(-0.8))
                        }
                    }
                    .padding(.horizontal, -8)
            }
            .accessibilityElement(children: .combine)

            ReceiptDivider()

            if summary.categories.isEmpty {
                Text("Bu ayda harcama yok.")
                    .foregroundStyle(Theme.fadedInk)
            }
            ForEach(summary.categories) { item in
                NavigationLink(value: item.category) {
                    CategoryTotalRow(item: item, monthTotal: summary.total)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Harcamaları göster")
            }

            if summary.vat > 0 {
                ReceiptDivider()
                LabeledContent("Fişlerde görünen KDV") {
                    Text(TurkishAmount.displayText(for: summary.vat))
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                }
                .font(.subheadline)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { TornPaper().fill(Theme.paper) }
    }
}

private struct CategoryTotalRow: View {
    let item: MonthlySummary.CategoryTotal
    let monthTotal: Decimal

    var body: some View {
        HStack(spacing: 12) {
            CategoryTile(category: item.category)

            VStack(spacing: 7) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        name
                        Spacer(minLength: 8)
                        amount
                    }
                    VStack(alignment: .leading) {
                        name
                        amount
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack(spacing: 10) {
                    ProgressView(value: share)
                        .tint(item.category.color)
                        .accessibilityHidden(true)
                    Text(share, format: .percent.precision(.fractionLength(0)))
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(Theme.fadedInk)
                        .frame(minWidth: 36, alignment: .trailing)
                }
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.fadedInk)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private var name: some View {
        Text(item.category.title).fontWeight(.semibold)
    }

    private var amount: some View {
        Text(TurkishAmount.displayText(for: item.total))
            .fontWeight(.semibold)
            .monospacedDigit()
    }

    private var share: Double {
        NSDecimalNumber(decimal: item.total / monthTotal).doubleValue
    }
}

#Preview("Boş") {
    SummaryView()
        .modelContainer(for: Expense.self, inMemory: true)
}
