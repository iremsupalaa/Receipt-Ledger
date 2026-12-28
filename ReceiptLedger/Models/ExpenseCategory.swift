import Foundation

/// Raw values are stored on disk, so renaming one needs a data migration.
enum ExpenseCategory: String, CaseIterable, Identifiable {
    case groceries
    case dining
    case fuel
    case transport
    case health
    case clothing
    case bills
    case entertainment
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .groceries: "Market"
        case .dining: "Yeme içme"
        case .fuel: "Yakıt"
        case .transport: "Ulaşım"
        case .health: "Sağlık"
        case .clothing: "Giyim"
        case .bills: "Fatura"
        case .entertainment: "Eğlence"
        case .other: "Diğer"
        }
    }

    var symbolName: String {
        switch self {
        case .groceries: "cart"
        case .dining: "fork.knife"
        case .fuel: "fuelpump"
        case .transport: "bus"
        case .health: "cross.case"
        case .clothing: "tshirt"
        case .bills: "bolt"
        case .entertainment: "ticket"
        case .other: "tag"
        }
    }
}
