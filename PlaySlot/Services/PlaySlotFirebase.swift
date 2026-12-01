import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation

enum PlaySlotFirebase {
    static var auth: Auth { Auth.auth() }
    static var database: Firestore { Firestore.firestore() }

    static func configure() -> Bool {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let options = FirebaseOptions(contentsOfFile: path),
              options.bundleID == Bundle.main.bundleIdentifier else { return false }

        FirebaseApp.configure(options: options)
        return true
    }
}
