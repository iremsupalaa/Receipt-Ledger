//
//  MonthlyChart.swift
//  ReceiptLedger
//
//  Created by İremsu Pala on 29.12.2026.
//


import Charts
import SwiftUI

/// One bar per month, for at most 12 months. Tapping a bar selects that month.
struct MonthlyChart: View {
    let months: [MonthlySummary.MonthTotal]
    @Binding var selection: Date

    var body: some View {
        Chart(months) { item in
            BarMark(
                x: .value("Ay", label(for: item)),
                y: .value("Toplam", item.total),
                width: .ratio(0.6)
            )
            .cornerRadius(4)
            .foregroundStyle(item.month == selection ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.systemGray3)))
            .accessibilityLabel(item.month.formatted(.dateTime.month(.wide).year()))
            .accessibilityValue(TurkishAmount.displayText(for: item.total))
        }
        .chartXAxis {
            AxisMarks { _ in AxisValueLabel() }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine()
                AxisValueLabel(format: Decimal.FormatStyle.number.notation(.compactName))
            }
        }
        .chartXSelection(value: tappedLabel)
        // On its own, chartXSelection only reacts to a longer press.
        .chartGesture { chart in
            SpatialTapGesture().onEnded { chart.selectXValue(at: $0.location.x) }
        }
        .frame(height: 180)
    }

    private func label(for item: MonthlySummary.MonthTotal) -> String {
        item.month.formatted(.dateTime.month(.abbreviated))
    }

    private var tappedLabel: Binding<String?> {
        Binding {
            nil
        } set: { tapped in
            guard let item = months.first(where: { label(for: $0) == tapped }) else { return }
            selection = item.month
        }
    }
}
