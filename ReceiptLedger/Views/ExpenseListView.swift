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
    @State private var isShowingCamera = false
    @State private var cameraResult: Result<Data?, any Error>?
    @State private var cameraPage: Data?
    @State private var cameraFailed = false
    @State private var scanFailed = false

    private var isReading: Bool { photo != nil || cameraPage != nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                MonthHeader(expenses: expenses)
                expenseList
            }
            .background(Theme.ground)
            .overlay {
                if isReading {
                    ProgressView("Fiş okunuyor…")
                        .padding(24)
                        .background(.regularMaterial, in: .rect(cornerRadius: 16))
                }
            }
            .safeAreaInset(edge: .bottom) { addButtons }
            .navigationTitle("Fiş Defteri")
            .toolbar(.hidden, for: .navigationBar)
            .photosPicker(isPresented: $isPickingPhoto, selection: $photo, matching: .images)
            .fullScreenCover(isPresented: $isShowingCamera, onDismiss: finishCamera) {
                ReceiptCamera { result in
                    cameraResult = result
                    isShowingCamera = false
                }
                .ignoresSafeArea()
            }
            .task(id: photo) { await readPhoto() }
            .task(id: cameraPage) { await readCameraPage() }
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
            .alert("Kamera açılamadı", isPresented: $cameraFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Ayarlar'da kamera izninin açık olduğunu kontrol et ya da fişi fotoğraftan oku.")
            }
            .alert("Fiş okunamadı", isPresented: $scanFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Daha net bir fotoğraf seç ya da harcamayı elle ekle.")
            }
        }
    }

    @ViewBuilder
    private var expenseList: some View {
        if expenses.isEmpty {
            ContentUnavailableView(
                "Defterin boş",
                systemImage: "doc.text",
                description: Text("İlk fişini okut, tutarı ve tarihi senin için yazalım.")
            )
        } else {
            List {
                ForEach(ExpenseDay.grouped(expenses)) { day in
                    Section {
                        ForEach(day.expenses) { expense in
                            Button {
                                sheet = .edit(expense)
                            } label: {
                                ExpenseRow(expense: expense)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Düzenlemek için aç")
                        }
                        .onDelete { delete(at: $0, in: day.expenses) }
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
        }
    }

    /// Every way to add an expense, within reach of the thumb.
    private var addButtons: some View {
        HStack(spacing: 10) {
            Button {
                if ReceiptCamera.isAvailable { isShowingCamera = true } else { isPickingPhoto = true }
            } label: {
                Label("Fiş okut", systemImage: "doc.text.viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(Theme.onMarker)
                    .background(Theme.marker, in: .capsule)
            }
            if ReceiptCamera.isAvailable {
                roundButton("Fotoğraftan oku", systemImage: "photo") { isPickingPhoto = true }
            }
            roundButton("Elle ekle", systemImage: "square.and.pencil") { sheet = .new }
        }
        .buttonStyle(.plain)
        .disabled(isReading)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 10)
        .background {
            // Rows fade out before they reach the buttons.
            LinearGradient(
                stops: [.init(color: Theme.ground.opacity(0), location: 0), .init(color: Theme.ground, location: 0.25)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }

    private func roundButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(Theme.ledger, in: .circle)
                .overlay { Circle().strokeBorder(.white.opacity(0.15)) }
        }
        .accessibilityLabel(title)
    }

    /// Runs once the camera has closed, because the form can't open while it is still on screen.
    private func finishCamera() {
        switch cameraResult {
        case .success(let page): cameraPage = page
        case .failure: cameraFailed = true
        case nil: break
        }
        cameraResult = nil
    }

    private func readCameraPage() async {
        guard let cameraPage else { return }
        await read { cameraPage }
        self.cameraPage = nil
    }

    private func readPhoto() async {
        guard let photo else { return }
        await read { try await photo.loadTransferable(type: Data.self) }
        // Cleared last, so the same photo can be picked again.
        self.photo = nil
    }

    /// Opens the form with the values in the image, or says that nothing could be read.
    private func read(_ load: () async throws -> Data?) async {
        do {
            guard let data = try await load() else { throw CocoaError(.fileReadUnknown) }
            let receipt = try await ReceiptScanner.scan(data)
            if receipt == ParsedReceipt() {
                scanFailed = true
            } else {
                sheet = .scanned(receipt)
            }
        } catch {
            scanFailed = true
        }
    }

    private func delete(at offsets: IndexSet, in expenses: [Expense]) {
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

/// This month's total on a strip of green with a torn edge.
private struct MonthHeader: View {
    let expenses: [Expense]
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.system

    var body: some View {
        let totals = MonthlySummary.monthTotals(last: 2, endingAt: .now, expenses: expenses)
        VStack(alignment: .leading, spacing: 2) {
            Text("\(Date.now.formatted(.dateTime.month(.wide))) harcaman")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.85))
            Text(TurkishAmount.displayText(for: totals.last?.total ?? 0))
                .font(.largeTitle.weight(.heavy))
                .fontWidth(.expanded)
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            if let previous = totals.first, previous.total > 0 {
                Text("\(previous.month.formatted(.dateTime.month(.wide))) toplamı \(TurkishAmount.displayText(for: previous.total))")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        // The header doesn't scroll, so it must leave room for the list.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .animation(.snappy, value: totals.last?.total)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .overlay(alignment: .topTrailing) { appearanceMenu }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 26)
        .background {
            TornPaper(edges: .bottom)
                .fill(Theme.ledger)
                .ignoresSafeArea(edges: .top)
        }
    }

    private var appearanceMenu: some View {
        Menu {
            Picker("Görünüm", selection: $appearance) {
                ForEach(Appearance.allCases) { option in
                    Label(option.title, systemImage: option.symbolName).tag(option)
                }
            }
        } label: {
            Image(systemName: appearance.symbolName)
                .font(.headline)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.14), in: .circle)
        }
        .accessibilityLabel("Görünüm")
        .accessibilityValue(appearance.title)
    }
}

struct DayHeader: View {
    let day: ExpenseDay

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            if day.expenses.count > 1 {
                Text(TurkishAmount.displayText(for: day.total))
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Theme.fadedInk)
            }
        }
        .textCase(nil)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.vertical, 6)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(Theme.ground)
        .listRowInsets(EdgeInsets())
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day.day) { return "Bugün" }
        if calendar.isDateInYesterday(day.day) { return "Dün" }
        let isThisYear = calendar.isDate(day.day, equalTo: .now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.day().month(.wide)
        return day.day.formatted(isThisYear ? style.weekday(.wide) : style.year())
    }
}

#Preview("Boş") {
    ExpenseListView()
        .modelContainer(for: Expense.self, inMemory: true)
}
