import Combine
import FirebaseAuth
import FirebaseFirestore
import Foundation

@MainActor
final class AuthService: ObservableObject {
    @Published private(set) var player: Player?
    @Published private(set) var loadingSession = true
    @Published private(set) var needsProfile = false
    @Published private(set) var signedIn = false
    @Published private(set) var busy = false
    @Published var message: String?

    private var listener: AuthStateDidChangeListenerHandle?

    func listen() {
        guard listener == nil else { return }
        listener = PlaySlotFirebase.auth.addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                guard let self, !self.busy else { return }
                await self.loadProfile(user)
            }
        }
    }

    func signIn(email: String, password: String) async {
        busy = true
        message = nil
        defer { busy = false }
        do {
            let result = try await PlaySlotFirebase.auth.signIn(withEmail: email, password: password)
            await loadProfile(result.user)
        } catch {
            message = readable(error)
        }
    }

    func register(name: String, email: String, password: String) async {
        busy = true
        message = nil
        defer { busy = false }
        do {
            let result = try await PlaySlotFirebase.auth.createUser(withEmail: email, password: password)
            await saveStudentProfile(name: name, user: result.user)
        } catch {
            message = readable(error)
        }
    }

    func finishProfile(name: String) async {
        guard let user = PlaySlotFirebase.auth.currentUser else { return }
        busy = true
        message = nil
        defer { busy = false }
        await saveStudentProfile(name: name, user: user)
    }

    func retryProfile() async {
        message = nil
        await loadProfile(PlaySlotFirebase.auth.currentUser)
    }

    func signOut() {
        do {
            try PlaySlotFirebase.auth.signOut()
            player = nil
            needsProfile = false
            signedIn = false
            loadingSession = false
            message = nil
        } catch {
            message = readable(error)
        }
    }

    private func loadProfile(_ user: User?) async {
        signedIn = user != nil
        loadingSession = true
        defer { loadingSession = false }
        guard let user else {
            player = nil
            needsProfile = false
            return
        }

        do {
            let document = try await PlaySlotFirebase.database.collection("users")
                .document(user.uid).getDocument(source: .server)
            guard PlaySlotFirebase.auth.currentUser?.uid == user.uid else { return }
            player = Player(document: document)
            needsProfile = !document.exists
            message = document.exists && player == nil ? "Your PlaySlot profile is incomplete." : nil
        } catch {
            guard PlaySlotFirebase.auth.currentUser?.uid == user.uid else { return }
            player = nil
            needsProfile = false
            message = "We couldn't load your profile. Check your connection and try again."
        }
    }

    private func saveStudentProfile(name: String, user: User) async {
        signedIn = true
        do {
            let reference = PlaySlotFirebase.database.collection("users").document(user.uid)
            let document = try await reference.getDocument(source: .server)
            if !document.exists {
                try await reference.setData([
                    "id": user.uid, "name": name, "email": user.email ?? "",
                    "role": AccountRole.student.rawValue, "createdAt": FieldValue.serverTimestamp()
                ])
            }
            await loadProfile(user)
        } catch {
            needsProfile = true
            message = "Your account is signed in. Try saving your PlaySlot profile again."
        }
    }

    private func readable(_ error: Error) -> String {
        switch AuthErrorCode(rawValue: (error as NSError).code) {
        case .invalidEmail: return "Enter a valid email address."
        case .wrongPassword, .invalidCredential, .userNotFound: return "Check your email and password."
        case .emailAlreadyInUse: return "An account already uses this email."
        case .weakPassword: return "Choose a password of at least six characters."
        case .networkError: return "Check your internet connection and try again."
        case .tooManyRequests: return "Too many attempts. Please try again later."
        default: return error.localizedDescription
        }
    }
}
