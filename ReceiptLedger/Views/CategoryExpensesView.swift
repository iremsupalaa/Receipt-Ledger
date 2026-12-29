import SwiftData
import SwiftUI

/// The expenses behind one line of the monthly receipt.
struct CategoryExpensesView: View {
    let category: ExpenseCategory
    let month: Date

    @Query(sort: [
        SortDescriptor(\Expense.date, order: .reverse),
        SortDescriptor(\Expense.createdAt, order: .reverse),
    ])
    private var allExpenses: [Expense]
    @State private var edited: Expense?

    var body: some View {
        let expenses = allExpenses.filter {
            $0.category == category && Calendar.current.isDate($0.date, equalTo: month, toGranularity: .month)
        }
        List {
            VStack(alignment: .leading, spacing: 2) {
                Text(month, format: .dateTime.month(.wide).year())
                    .foregroundStyle(Theme.fadedInk)
                Text(TurkishAmount.displayText(for: expenses.reduce(0) { $0 + $1.total }))
                    .font(.largeTitle.weight(.heavy))
                    .fontWidth(.expanded)
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 12, trailing: 20))

            ForEach(ExpenseDay.grouped(expenses)) { day in
                Section {
                    ForEach(day.expenses) { expense in
                        Button {
                            edited = expense
                        } label: {
                            ExpenseRow(expense: expense)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Düzenlemek için aç")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 7, leading: 20, bottom: 7, trailing: 20))
                } header: {
                    DayHeader(day: day)
                }
            }
        }
        .listStyle(.plain)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .background(Theme.ground)
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .sheet(item: $edited) { ExpenseFormView(expense: $0) }
    }
}
