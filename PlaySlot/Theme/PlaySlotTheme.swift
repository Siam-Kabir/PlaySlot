import SwiftUI

enum PlaySlotTheme {
    static let forest = color(0x166534)
    static let accent = color(0x22C55E)
    static let soft = color(0xF0FDF4)
    static let background = color(0xF8FAFC)
    static let ink = color(0x17251D)
    static let muted = color(0x64748B)
    static let border = color(0xE2E8F0)
    static let destructive = color(0xDC2626)

    private static func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }
}

struct PlaySlotButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(.white)
            .background(PlaySlotTheme.forest.opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.45),
                        in: RoundedRectangle(cornerRadius: 12))
    }
}

extension View {
    func playSlotCard(fill: Color = .white) -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16).strokeBorder(PlaySlotTheme.border)
                    .allowsHitTesting(false)
            }
    }

    func playSlotPage() -> some View {
        foregroundStyle(PlaySlotTheme.ink)
            .background(PlaySlotTheme.background.ignoresSafeArea())
    }
}
