import Charts
import SwiftUI

/// One bar per month, for at most 12 months, drawn for the green background. Tapping a bar selects that month.
struct MonthlyChart: View {
    let months: [MonthlySummary.MonthTotal]
    @Binding var selection: Date

    var body: some View {
        Chart(months) { item in
            let isSelected = item.month == selection
            BarMark(
                x: .value("Ay", label(for: item)),
                y: .value("Toplam", item.total),
                width: .ratio(0.72)
            )
            .cornerRadius(5)
            .foregroundStyle(isSelected ? Theme.marker : .white.opacity(0.28))
            .accessibilityLabel(item.month.formatted(.dateTime.month(.wide).year()))
            .accessibilityValue(TurkishAmount.displayText(for: item.total))
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let name = value.as(String.self) {
                        Text(name)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(name == selectedLabel ? 1 : 0.7))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(.white.opacity(0.14))
                AxisValueLabel(format: Decimal.FormatStyle.number.notation(.compactName))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .chartYScale(domain: 0...max(1, months.map(\.total).max() ?? 1))
        .chartXSelection(value: tappedLabel)
        // On its own, chartXSelection only reacts to a longer press.
        .chartGesture { chart in
            SpatialTapGesture().onEnded { chart.selectXValue(at: $0.location.x) }
        }
        .frame(height: 150)
        // Six labels have to fit side by side.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func label(for item: MonthlySummary.MonthTotal) -> String {
        item.month.formatted(.dateTime.month(.abbreviated))
    }

    private var selectedLabel: String? {
        months.first { $0.month == selection }.map(label)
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
