import SwiftUI
import UIKit

// One palette and one set of surfaces for every screen.
enum Theme {
    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    static let background = adaptive(
        light: UIColor(red: 0.965, green: 0.969, blue: 0.949, alpha: 1),
        dark: UIColor(red: 0.063, green: 0.102, blue: 0.090, alpha: 1)
    )
    static let surface = adaptive(
        light: .white,
        dark: UIColor(red: 0.105, green: 0.157, blue: 0.137, alpha: 1)
    )
    static let ink = adaptive(
        light: UIColor(red: 0.094, green: 0.157, blue: 0.137, alpha: 1),
        dark: UIColor(red: 0.937, green: 0.965, blue: 0.945, alpha: 1)
    )
    static let muted = adaptive(
        light: UIColor(red: 0.380, green: 0.451, blue: 0.416, alpha: 1),
        dark: UIColor(red: 0.659, green: 0.745, blue: 0.690, alpha: 1)
    )
    static let line = adaptive(
        light: UIColor(red: 0.862, green: 0.898, blue: 0.859, alpha: 1),
        dark: UIColor(red: 0.208, green: 0.294, blue: 0.247, alpha: 1)
    )
    static let accent = adaptive(
        light: UIColor(red: 0.059, green: 0.443, blue: 0.353, alpha: 1),
        dark: UIColor(red: 0.455, green: 0.839, blue: 0.647, alpha: 1)
    )
    static let accentSoft = adaptive(
        light: UIColor(red: 0.878, green: 0.949, blue: 0.890, alpha: 1),
        dark: UIColor(red: 0.129, green: 0.247, blue: 0.180, alpha: 1)
    )
    static let action = Color(red: 0.055, green: 0.380, blue: 0.310)
    static let hero = Color(red: 0.063, green: 0.230, blue: 0.196)
    static let mint = Color(red: 0.553, green: 0.878, blue: 0.698)
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .background(Theme.action.opacity(isEnabled ? 1 : 0.45),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct RootView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var taskVM: TaskViewModel

    var body: some View {
        Group {
            if auth.user != nil {
                TaskListView()
            } else {
                AuthView()
            }
        }
        .tint(Theme.accent)
        .onAppear {
            if let uid = auth.user?.uid {
                taskVM.start(userId: uid)
            }
        }
        .onChange(of: auth.user?.uid) { newValue in
            if let uid = newValue {
                taskVM.start(userId: uid)
            } else {
                taskVM.stop()
            }
        }
    }
}
