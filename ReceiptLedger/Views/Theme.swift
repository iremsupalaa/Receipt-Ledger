import SwiftUI

/// The app's colors: a dark green ledger, white receipt paper and a yellow highlighter.
enum Theme {
    /// Behind the header and the monthly receipt.
    static let ledger = Color(light: 0x0B4A3C, dark: 0x0C4438)
    /// Behind lists and forms.
    static let ground = Color(light: 0xE8EEEB, dark: 0x0E1513)
    static let paper = Color(light: 0xFFFFFF, dark: 0x17211E)
    static let ink = Color(light: 0x10211C, dark: 0xEEF4F1)
    /// Less important text. Darker than the system's gray, which is too faint on `ground`.
    static let fadedInk = ink.opacity(0.68)
    /// Buttons and links. Readable on `ground` and `paper`.
    static let accent = Color(light: 0x0B6B54, dark: 0x5FD3AE)
    static let marker = Color(light: 0xFFE14D, dark: 0xFFE14D)
    /// Text on `marker`, which is yellow in dark mode too.
    static let onMarker = Color(light: 0x10211C, dark: 0x10211C)
}

extension ExpenseCategory {
    var color: Color {
        switch self {
        case .groceries: Color(light: 0x1B8A5D, dark: 0x1B8A5D)
        case .dining: Color(light: 0xD4501F, dark: 0xD4501F)
        case .fuel: Color(light: 0x475A6B, dark: 0x5B7084)
        case .transport: Color(light: 0x2A67D4, dark: 0x2A67D4)
        case .health: Color(light: 0xCF2F4E, dark: 0xCF2F4E)
        case .clothing: Color(light: 0x8447CC, dark: 0x8447CC)
        case .bills: Color(light: 0xA06C00, dark: 0xA06C00)
        case .entertainment: Color(light: 0xBD3692, dark: 0xBD3692)
        case .other: Color(light: 0x6B7280, dark: 0x6B7280)
        }
    }
}

/// White category symbol on a tile in the category's color. Makes room for the text at the largest text sizes.
struct CategoryTile: View {
    let category: ExpenseCategory
    @ScaledMetric(relativeTo: .body) private var size = 42.0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if !typeSize.isAccessibilitySize {
            Image(systemName: category.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(category.color, in: .rect(cornerRadius: size * 0.28))
                .accessibilityHidden(true)
        }
    }
}

/// A rectangle with torn edges, like paper from a cash register.
nonisolated struct TornPaper: Shape {
    var edges: Edge.Set = .vertical
    private let toothWidth = 12.0
    private let toothHeight = 7.0

    func path(in rect: CGRect) -> Path {
        // Whole teeth only, so both corners look the same.
        let count = max(1, Int(rect.width / toothWidth))
        let half = rect.width / Double(count) / 2
        let top = edges.contains(.top) ? toothHeight : 0
        let bottom = edges.contains(.bottom) ? toothHeight : 0

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + top))
        for step in 1...(count * 2) {
            let y = step.isMultiple(of: 2) ? rect.minY + top : rect.minY
            path.addLine(to: CGPoint(x: rect.minX + Double(step) * half, y: y))
        }
        for step in (0...(count * 2)).reversed() {
            let y = step.isMultiple(of: 2) ? rect.maxY - bottom : rect.maxY
            path.addLine(to: CGPoint(x: rect.minX + Double(step) * half, y: y))
        }
        path.closeSubpath()
        return path
    }
}

/// The dashed line between two parts of a receipt.
struct ReceiptDivider: View {
    var body: some View {
        Line()
            .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            .foregroundStyle(Theme.ink.opacity(0.3))
            .frame(height: 1.5)
            .accessibilityHidden(true)
    }

    private nonisolated struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}

extension Color {
    /// `@Sendable`, because SwiftUI also resolves colors outside the main thread.
    nonisolated fileprivate init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { @Sendable traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    nonisolated fileprivate convenience init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
