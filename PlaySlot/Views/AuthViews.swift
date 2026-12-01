import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthService

    var body: some View {
        Group {
            if auth.loadingSession {
                ProgressView("Loading PlaySlot…")
            } else if let player = auth.player {
                if player.role == .admin {
                    AdminView(player: player)
                } else {
                    StudentTabs(player: player)
                }
            } else {
                AuthView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .playSlotPage()
        .task { auth.listen() }
    }
}

struct AuthView: View {
    @EnvironmentObject private var auth: AuthService
    @State private var registering = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var needsName: Bool { auth.needsProfile || (registering && !auth.signedIn) }
    private var validName: Bool { !cleanName.isEmpty && cleanName.count <= 80 }
    private var valid: Bool {
        if auth.needsProfile { return validName }
        return cleanEmail.contains("@") && password.count >= 6 && (!needsName || validName)
    }

    private var formTitle: String {
        if auth.needsProfile { return "Finish your profile" }
        if auth.signedIn { return "Load your profile" }
        return registering ? "Create an account" : "Sign in"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "sportscourt.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(PlaySlotTheme.forest, in: RoundedRectangle(cornerRadius: 14))
                    Text("PlaySlot").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Text("Your game. Your time.").foregroundStyle(PlaySlotTheme.muted)
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text(formTitle)
                        .font(.title2.bold())
                    if needsName {
                        TextField("Full name", text: $name).textContentType(.name)
                            .textFieldStyle(.roundedBorder)
                    }
                    if !auth.signedIn {
                        TextField("Email", text: $email)
                            .accessibilityIdentifier("login-email")
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                        SecureField("Password", text: $password)
                            .accessibilityIdentifier("login-password")
                            .textContentType(registering ? .newPassword : .password)
                            .textFieldStyle(.roundedBorder)
                        if registering {
                            Text("Use at least six characters.").font(.footnote)
                                .foregroundStyle(PlaySlotTheme.muted)
                        }
                    }
                    if let message = auth.message {
                        Text(message).font(.footnote).foregroundStyle(PlaySlotTheme.destructive)
                    }
                    if !auth.signedIn || auth.needsProfile {
                        Button {
                            Task {
                                if auth.needsProfile {
                                    await auth.finishProfile(name: cleanName)
                                } else if registering {
                                    await auth.register(name: cleanName, email: cleanEmail, password: password)
                                } else {
                                    await auth.signIn(email: cleanEmail, password: password)
                                }
                            }
                        } label: {
                            if auth.busy {
                                ProgressView().tint(.white)
                            } else {
                                Text(auth.needsProfile ? "Save profile" : (registering ? "Register as a student" : "Sign in"))
                            }
                        }
                        .buttonStyle(PlaySlotButton())
                        .accessibilityIdentifier("login-submit")
                        .disabled(!valid || auth.busy)
                    }

                    if auth.signedIn {
                        Button("Sign out") { auth.signOut() }
                        Button("Reload profile") { Task { await auth.retryProfile() } }
                    } else {
                        Button(registering ? "Already registered? Sign in" : "New to PlaySlot? Register") {
                            registering.toggle()
                            password = ""
                            auth.message = nil
                        }
                        .disabled(auth.busy)
                    }
                }
                .playSlotCard()
            }
            .frame(maxWidth: 440)
            .padding(.horizontal, 20)
            .padding(.vertical, 32)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .playSlotPage()
    }
}

struct ProfileView: View {
    let player: Player
    @EnvironmentObject private var auth: AuthService
    @State private var confirming = false

    var body: some View {
        List {
            Section("Account") {
                LabeledContent("Name", value: player.name)
                LabeledContent("Email", value: player.email)
                LabeledContent("Role", value: player.role.title)
            }
            if let message = auth.message {
                Text(message).foregroundStyle(PlaySlotTheme.destructive)
            }
            Button("Sign out", role: .destructive) { confirming = true }
        }
        .navigationTitle("Profile")
        .confirmationDialog("Sign out of PlaySlot?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { auth.signOut() }
        }
    }
}
