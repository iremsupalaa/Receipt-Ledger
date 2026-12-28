import SwiftData
import SwiftUI

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [
        SortDescriptor(\Expense.date, order: .reverse),
        SortDescriptor(\Expense.createdAt, order: .reverse),
    ])
    private var expenses: [Expense]

    @State private var sheet: Sheet?
    @State private var deleteFailed = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(expenses) { expense in
                    Button {
                        sheet = .edit(expense)
                    } label: {
                        ExpenseRow(expense: expense)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Düzenlemek için aç")
                }
                .onDelete(perform: delete)
            }
            .overlay {
                if expenses.isEmpty {
                    ContentUnavailableView(
                        "Henüz harcama yok",
                        systemImage: "doc.text",
                        description: Text("İlk harcamanı eklemek için + düğmesine dokun.")
                    )
                }
            }
            .navigationTitle("Fiş Defteri")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Harcama ekle", systemImage: "plus") { sheet = .new }
                }
            }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .new: ExpenseFormView()
                case .edit(let expense): ExpenseFormView(expense: expense)
                }
            }
            .alert("Harcama silinemedi", isPresented: $deleteFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Harcama listende duruyor. Biraz sonra yeniden dene.")
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(expenses[index])
        }
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            deleteFailed = true
        }
    }

    private enum Sheet: Identifiable {
        case new
        case edit(Expense)

        var id: PersistentIdentifier? {
            switch self {
            case .new: nil
            case .edit(let expense): expense.persistentModelID
            }
        }
    }
}

#Preview("Boş") {
    ExpenseListView()
        .modelContainer(for: Expense.self, inMemory: true)
}
