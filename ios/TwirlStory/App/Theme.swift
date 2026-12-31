import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0,
                  opacity: alpha)
    }

    init(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        self.init(hex: UInt(cleaned, radix: 16) ?? 0)
    }
}

/// 配色取自六位 Twirlywoos 布偶角色（见设计稿第 3 章）
enum Theme {
    static let screen = Color(hex: 0xFFFCF4)
    static let cream = Color(hex: 0xFFF7E8)
    static let creamDeep = Color(hex: 0xFBEBC5)
    static let ink = Color(hex: 0x1F2D3D)
    static let ink2 = Color(hex: 0x5F7185)
    static let line = Color(hex: 0xF0DFC4)
    static let blue = Color(hex: 0x1F8FC4)
    static let blueSoft = Color(hex: 0xC9EEFB)
    static let blueTint = Color(hex: 0xDEF2FC)
    static let deep = Color(hex: 0x0F76A6)
    static let red = Color(hex: 0xF2614B)
    static let redDeep = Color(hex: 0xD92D36)
    static let yellow = Color(hex: 0xF7C63F)
    static let yellowDeep = Color(hex: 0xDB9315)
    static let yellowSoft = Color(hex: 0xFFF3D1)
    static let orange = Color(hex: 0xF8A04A)
    static let orangeSoft = Color(hex: 0xFFE3C4)
    static let orangeInk = Color(hex: 0x9A4E0E)
    static let chipBg = Color(hex: 0xF7ECD6)
    static let softCoral = Color(hex: 0xFFE6E1)
    static let neutralAvatar = Color(hex: 0x93A5B8)
    static let greenSoft = Color(hex: 0xDDF3DF)
    static let greenInk = Color(hex: 0x2E7D46)
}

struct LabeledOption: Identifiable, Hashable {
    let id: String
    let label: String
}

/// 按比例填充并裁切的图片，避免 scaledToFill 撑破布局
struct FillImage: View {
    let name: String
    var body: some View {
        Color.clear
            .overlay(Image(name).resizable().scaledToFill())
            .clipped()
            .contentShape(Rectangle())
    }
}

struct ChipLabel: View {
    let title: String
    var isOn: Bool = false
    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: isOn ? .bold : .medium, design: .rounded))
            .foregroundStyle(isOn ? Color.white : Theme.ink2)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(isOn ? Theme.ink : Theme.chipBg))
    }
}

struct TagBadge: View {
    let text: String
    var background: Color = Theme.blueSoft
    var foreground: Color = Theme.ink
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(background))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var background: Color = Theme.deep
    var foreground: Color = .white
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(foreground)
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(background.opacity(configuration.isPressed ? 0.82 : 1)))
    }
}

struct GhostButtonStyle: ButtonStyle {
    var tint: Color = Theme.deep
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.7 : 1)))
            .overlay(Capsule().stroke(tint, lineWidth: 1.5))
    }
}
