//
//  SummaryView.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import SwiftData
import SwiftUI

/// Spending of one month by category, next to the months around it.
struct SummaryView: View {
    @Query private var expenses: [Expense]
    @State private var month = Self.startOfMonth(.now)

    private static let chartLength = 6

    var body: some View {
        NavigationStack {
            Group {
                if expenses.isEmpty {
                    ContentUnavailableView(
                        "Henüz özet yok",
                        systemImage: "chart.bar",
                        description: Text("Harcama ekledikçe aylık toplamların burada görünür.")
                    )
                } else {
                    summaryList
                }
            }
            .navigationTitle("Özet")
        }
    }

    private var summaryList: some View {
        let summary = MonthlySummary(monthOf: month, expenses: expenses)
        return List {
            Section {
                monthPicker
                VStack(alignment: .leading, spacing: 4) {
                    Text(TurkishAmount.displayText(for: summary.total))
                        .font(.largeTitle.bold())
                    if summary.vat > 0 {
                        Text("Fişlerde görünen KDV: \(TurkishAmount.displayText(for: summary.vat))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                MonthlyChart(months: chartMonths, selection: $month)
                    .padding(.vertical, 8)
            }
            .listRowSeparator(.hidden)

            Section("Kategoriler") {
                if summary.categories.isEmpty {
                    Text("Bu ayda harcama yok.")
                        .foregroundStyle(.secondary)
                }
                ForEach(summary.categories) { item in
                    CategoryTotalRow(item: item, monthTotal: summary.total)
                }
            }
        }
    }

    private var monthPicker: some View {
        HStack {
            Button("Önceki ay", systemImage: "chevron.left") { moveMonth(by: -1) }
            Spacer()
            Text(month, format: .dateTime.month(.wide).year())
                .font(.headline)
            Spacer()
            Button("Sonraki ay", systemImage: "chevron.right") { moveMonth(by: 1) }
                .disabled(month >= Self.startOfMonth(.now))
        }
        .labelStyle(.iconOnly)
        // Without this, a tap anywhere in the row would press both buttons.
        .buttonStyle(.borderless)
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

    private func moveMonth(by value: Int) {
        month = Calendar.current.date(byAdding: .month, value: value, to: month) ?? month
    }

    private static func startOfMonth(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }
}

private struct CategoryTotalRow: View {
    let item: MonthlySummary.CategoryTotal
    let monthTotal: Decimal

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.category.symbolName)
                .foregroundStyle(.tint)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                HStack {
                    Text(item.category.title)
                    Spacer()
                    Text(TurkishAmount.displayText(for: item.total))
                        .monospacedDigit()
                }
                HStack {
                    ProgressView(value: share)
                        .accessibilityHidden(true)
                    Text(share, format: .percent.precision(.fractionLength(0)))
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 40, alignment: .trailing)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var share: Double {
        NSDecimalNumber(decimal: item.total / monthTotal).doubleValue
    }
}

#Preview("Boş") {
    SummaryView()
        .modelContainer(for: Expense.self, inMemory: true)
}
