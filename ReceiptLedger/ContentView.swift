import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Henüz harcama yok",
                systemImage: "doc.text",
                description: Text("Eklediğin harcamalar burada görünecek.")
            )
            .navigationTitle("Fiş Defteri")
        }
    }
}

#Preview {
    ContentView()
}
