import SwiftData
import SwiftUI

/// Adds a new expense, or edits `expense` when one is given.
struct ExpenseFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var expenses: [Expense]

    private let expense: Expense?
    private let original: ExpenseDraft
    @State private var draft: ExpenseDraft
    @State private var saveFailed = false
    @FocusState private var focusedField: ExpenseDraft.Field?

    init(expense: Expense? = nil) {
        let draft = expense.map(ExpenseDraft.init) ?? ExpenseDraft()
        self.expense = expense
        self.original = draft
        _draft = State(initialValue: draft)
    }

    /// Starts a new expense with the values read from a receipt.
    init(receipt: ParsedReceipt) {
        expense = nil
        original = ExpenseDraft()
        _draft = State(initialValue: ExpenseDraft(receipt))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    markedIfUnread(.merchant, "Fişten okunamadı, elle yaz.") {
                        TextField("İşletme adı", text: $draft.merchant)
                            .textInputAutocapitalization(.words)
                            .focused($focusedField, equals: .merchant)
                    }
                    markedIfUnread(.date, "Fişten okunamadı, bugün yazıldı.") {
                        DatePicker("Tarih", selection: $draft.date, in: ...Date.now, displayedComponents: .date)
                    }
                    Picker("Kategori", selection: $draft.category) {
                        ForEach(ExpenseCategory.allCases) { category in
                            Label(category.title, systemImage: category.symbolName).tag(category)
                        }
                    }
                }

                Section {
                    markedIfUnread(.total, "Fişten okunamadı, elle yaz.") {
                        amountField("Toplam", text: $draft.totalText, field: .total)
                    }
                    markedIfUnread(.vat, "Fişten okunamadı, fişte varsa yaz.") {
                        amountField("KDV (isteğe bağlı)", text: $draft.vatText, field: .vat)
                    }
                } header: {
                    Text("Tutar")
                } footer: {
                    if let amountMessage {
                        Text(amountMessage).foregroundStyle(.red)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(expense == nil ? "Yeni harcama" : "Harcamayı düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet", action: save)
                        .disabled(!draft.isValid)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") { focusedField = nil }
                }
            }
            .alert("Harcama kaydedilemedi", isPresented: $saveFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Yazdıkların duruyor. Yeniden kaydetmeyi dene.")
            }
        }
        .interactiveDismissDisabled(draft != original)        // `initial` covers a merchant that was read from a receipt.
        .onChange(of: draft.merchant, initial: true) {
            draft.suggest(CategorySuggester.category(for: draft.merchant, history: expenses))
        }
    }

    /// Shows a note under the field until the user changes it.
    private func markedIfUnread(
        _ field: ExpenseDraft.Field,
        _ note: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            content()
            if draft.unreadFields.contains(field) {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                    Text(note)
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
            }
        }
    }

    private func amountField(_ title: String, text: Binding<String>, field: ExpenseDraft.Field) -> some View {
        LabeledContent(title) {
            HStack(spacing: 4) {
                TextField("0,00", text: text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focusedField, equals: field)
                Text("₺")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Only covers mistakes in what was typed. Empty required fields just keep "Kaydet" disabled.
    private var amountMessage: String? {
        for problem in draft.problems {
            switch problem {
            case .missingMerchant, .missingTotal: continue
            case .invalidTotal: return "Toplamı 1.234,56 biçiminde, sıfırdan büyük yaz."
            case .invalidVAT: return "KDV'yi 123,45 biçiminde yaz."
            case .vatNotBelowTotal: return "KDV toplamdan küçük olmalı."
            }
        }
        return nil
    }

    private func save() {
        if let expense {
            guard draft.apply(to: expense) else { return }
        } else {
            guard let newExpense = draft.makeExpense() else { return }
            modelContext.insert(newExpense)
        }
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}

#Preview("Yeni") {
    ExpenseFormView()
        .modelContainer(for: Expense.self, inMemory: true)
}
