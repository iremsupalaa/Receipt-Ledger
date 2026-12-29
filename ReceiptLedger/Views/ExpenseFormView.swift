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
                    totalField
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                } footer: {
                    if let amountMessage {
                        Text(amountMessage)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                    }
                }

                Section {
                    markedIfUnread(.merchant, "Fişten okunamadı, elle yaz.") {
                        TextField("İşletme adı", text: $draft.merchant)
                            .font(.title3.weight(.semibold))
                            .textInputAutocapitalization(.words)
                            .focused($focusedField, equals: .merchant)
                    }
                    CategoryPicker(selection: $draft.category)
                        .padding(.vertical, 6)
                }
                .listRowBackground(Theme.paper)

                Section {
                    markedIfUnread(.date, "Fişten okunamadı, bugün yazıldı.") {
                        DatePicker("Tarih", selection: $draft.date, in: ...Date.now, displayedComponents: .date)
                    }
                    markedIfUnread(.vat, "Fişten okunamadı, fişte varsa yaz.") {
                        vatField
                    }
                }
                .listRowBackground(Theme.paper)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .listSectionSpacing(16)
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
            if draft.unreadFields.contains(field) { unreadNote(note) }
        }
    }

    private func unreadNote(_ note: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(note)
                .foregroundStyle(Theme.fadedInk)
        }
        .font(.footnote)
    }

    /// The amount comes first and largest, because it is the value worth checking.
    private var totalField: some View {
        VStack(spacing: 6) {
            Text("Toplam")
                .font(.headline)
                .foregroundStyle(Theme.fadedInk)
                .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("₺")
                    .foregroundStyle(Theme.fadedInk)
                    .accessibilityHidden(true)
                TextField("0,00", text: $draft.totalText)
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .total)
                    .fixedSize()
                    .accessibilityLabel("Toplam")
            }
            .font(.largeTitle.weight(.heavy))
            .fontWidth(.expanded)
            .foregroundStyle(Theme.ink)
            // Already large. Growing further would push the digits off the screen.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            if draft.unreadFields.contains(.total) {
                unreadNote("Fişten okunamadı, elle yaz.")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .contentShape(.rect)
        .onTapGesture { focusedField = .total }
    }

    private var vatField: some View {
        LabeledContent("KDV (isteğe bağlı)") {
            HStack(spacing: 4) {
                TextField("0,00", text: $draft.vatText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focusedField, equals: .vat)
                Text("₺")
                    .foregroundStyle(Theme.fadedInk)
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

/// All categories at once, so picking one takes a single tap.
private struct CategoryPicker: View {
    @Binding var selection: ExpenseCategory
    @ScaledMetric(relativeTo: .caption) private var columnWidth = 88.0

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: columnWidth), spacing: 8)], spacing: 8) {
            ForEach(ExpenseCategory.allCases) { category in
                let isSelected = category == selection
                Button {
                    selection = category
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: category.symbolName)
                            .font(.title3.weight(.semibold))
                            .frame(minHeight: 26)
                            .foregroundStyle(isSelected ? .white : category.color)
                            .accessibilityHidden(true)
                        Text(category.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isSelected ? .white : Theme.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(isSelected ? category.color : Theme.ground, in: .rect(cornerRadius: 12))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .animation(.snappy(duration: 0.2), value: selection)
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Kategori")
    }
}

#Preview("Yeni") {
    ExpenseFormView()
        .modelContainer(for: Expense.self, inMemory: true)
}
