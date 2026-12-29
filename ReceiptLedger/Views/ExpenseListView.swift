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
                if isReading {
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
                        if ReceiptCamera.isAvailable {
                            Button("Fişi tara", systemImage: "camera") { isShowingCamera = true }
                        }
                        Button("Fotoğraftan oku", systemImage: "photo") { isPickingPhoto = true }
                        Button("Elle ekle", systemImage: "square.and.pencil") { sheet = .new }
                    }
                    .disabled(isReading)
                }
            }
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
