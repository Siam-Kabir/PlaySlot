import SwiftUI

@main
struct PlaySlotApp: App {
    @StateObject private var auth = AuthService()
    private let configured: Bool

    init() {
        configured = PlaySlotFirebase.configure()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if configured {
                    RootView()
                        .environmentObject(auth)
                } else {
                    ScreenMessage(title: "Connect PlaySlot to Firebase",
                                  detail: "Add the GoogleService-Info.plist for this app and regenerate the Xcode project. See the README for setup steps.",
                                  icon: "exclamationmark.circle")
                        .padding(20)
                        .frame(maxHeight: .infinity)
                        .playSlotPage()
                }
            }
            .preferredColorScheme(.light)
            .tint(PlaySlotTheme.forest)
        }
    }
}
