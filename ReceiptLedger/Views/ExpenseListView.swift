import PhotosUI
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
    @State private var isPickingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var scanFailed = false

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
                if photo != nil {
                    ProgressView("Fiş okunuyor…")
                        .padding(24)
                        .background(.regularMaterial, in: .rect(cornerRadius: 16))
                } else if expenses.isEmpty {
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
                    Menu("Harcama ekle", systemImage: "plus") {
                        Button("Fotoğraftan oku", systemImage: "photo") { isPickingPhoto = true }
                        Button("Elle ekle", systemImage: "square.and.pencil") { sheet = .new }
                    }
                    .disabled(photo != nil)
                }
            }
            .photosPicker(isPresented: $isPickingPhoto, selection: $photo, matching: .images)
            .task(id: photo) { await scanPhoto() }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .new: ExpenseFormView()
                case .scanned(let receipt): ExpenseFormView(receipt: receipt)
                case .edit(let expense): ExpenseFormView(expense: expense)
                }
            }
            .alert("Harcama silinemedi", isPresented: $deleteFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Harcama listende duruyor. Biraz sonra yeniden dene.")
            }
            .alert("Fiş okunamadı", isPresented: $scanFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Daha net bir fotoğraf seç ya da harcamayı elle ekle.")
            }
        }
    }

    private func scanPhoto() async {
        guard let photo else { return }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else {
                throw CocoaError(.fileReadUnknown)
            }
            let receipt = try await ReceiptScanner.scan(data)
            if receipt == ParsedReceipt() {
                scanFailed = true
            } else {
                sheet = .scanned(receipt)
            }
        } catch {
            scanFailed = true
        }
        // Cleared last, so the same photo can be picked again.
        self.photo = nil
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
        case scanned(ParsedReceipt)
        case edit(Expense)

        var id: PersistentIdentifier? {
            switch self {
            case .new, .scanned: nil
            case .edit(let expense): expense.persistentModelID
            }
        }
    }
}

#Preview("Boş") {
    ExpenseListView()
        .modelContainer(for: Expense.self, inMemory: true)
}
