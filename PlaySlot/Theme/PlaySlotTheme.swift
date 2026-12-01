import SwiftUI

enum PlaySlotTheme {
    static let forest = color(0x13533B)
    static let pine = color(0x123D30)
    static let lime = color(0xD2F68D)
    static let soft = color(0xEAF3E9)
    static let background = color(0xF5F7F2)
    static let ink = color(0x182C24)
    static let muted = color(0x52645A)
    static let border = color(0xDDE6DA)
    static let destructive = color(0xB52828)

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
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(enabled ? .white : PlaySlotTheme.muted)
            .background(enabled ? PlaySlotTheme.forest : PlaySlotTheme.soft,
                        in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

extension View {
    func playSlotCard(fill: Color = .white, inset: CGFloat = 16) -> some View {
        padding(inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18).strokeBorder(PlaySlotTheme.border)
                    .allowsHitTesting(false)
            }
    }

    func playSlotPanel() -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PlaySlotTheme.pine, in: RoundedRectangle(cornerRadius: 22))
            .foregroundStyle(.white)
    }

    func playSlotField() -> some View {
        padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(PlaySlotTheme.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12).strokeBorder(PlaySlotTheme.border)
                    .allowsHitTesting(false)
            }
    }

    func playSlotPage() -> some View {
        foregroundStyle(PlaySlotTheme.ink)
            .background(PlaySlotTheme.background.ignoresSafeArea())
    }
}
