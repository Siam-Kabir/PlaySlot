import SwiftUI

struct AuthView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case login = "Sign in"
        case signUp = "Create account"
        var id: String { rawValue }
    }

    @EnvironmentObject private var auth: AuthViewModel

    @State private var mode: Mode = .login
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showReset = false
    @State private var resetEmail = ""

    private var isSignUp: Bool { mode == .signUp }

    private var isValid: Bool {
        let emailOK = email.contains("@") && email.contains(".")
        let passwordOK = password.count >= 6
        return emailOK && passwordOK && (!isSignUp || password == confirmPassword)
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    brand
                        .padding(.bottom, 44)

                    Text(isSignUp ? "Make room for\nwhat matters." : "Welcome back.\nLet's get focused.")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .tracking(-1.1)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(isSignUp
                         ? "Create your space for the things you want to get done."
                         : "Your plans are right where you left them.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 12)
                        .padding(.bottom, 32)

                    modeSwitcher
                        .padding(.bottom, 28)

                    form

                    HStack(spacing: 8) {
                        Image(systemName: "lock.shield")
                        Text("Your tasks stay in your own space.")
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 28)
                }
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 32)
                .padding(.bottom, 36)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .alert("Reset password", isPresented: $showReset) {
            TextField("Email", text: $resetEmail)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
            Button("Send link") {
                Task { await auth.resetPassword(email: resetEmail.trimmed) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("We'll email you a link to reset your password.")
        }
    }

    private var brand: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Theme.action, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text("SIAM TODO")
                    .font(.subheadline.weight(.heavy))
                    .tracking(1.6)
                    .foregroundStyle(Theme.ink)
                Text("A little more clarity, every day")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var modeSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(Mode.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { mode = item }
                    auth.clearMessages()
                } label: {
                    Text(item.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(mode == item ? Theme.ink : Theme.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background {
                            if mode == item {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.surface)
                                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 18) {
            if isSignUp {
                field("YOUR NAME", systemImage: "person") {
                    TextField("How should we call you?", text: $name)
                        .textContentType(.name)
                }
            }

            field("EMAIL ADDRESS", systemImage: "envelope") {
                TextField("you@example.com", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            field("PASSWORD", systemImage: "lock") {
                Group {
                    if showPassword {
                        TextField("At least 6 characters", text: $password)
                    } else {
                        SecureField("At least 6 characters", text: $password)
                    }
                }
                .textContentType(isSignUp ? .newPassword : .password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showPassword ? "Hide password" : "Show password")
            }

            if isSignUp {
                field("CONFIRM PASSWORD", systemImage: "lock.rotation") {
                    SecureField("Repeat your password", text: $confirmPassword)
                        .textContentType(.newPassword)
                }
                if !confirmPassword.isEmpty && password != confirmPassword {
                    Text("Passwords do not match.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            } else {
                Button("Forgot password?") {
                    resetEmail = email
                    showReset = true
                }
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .trailing)
            }

            if let error = auth.errorMessage {
                banner(error, systemImage: "exclamationmark.circle.fill", color: .red)
            }
            if let info = auth.infoMessage {
                banner(info, systemImage: "checkmark.circle.fill", color: Theme.accent)
            }

            Button {
                Task {
                    if isSignUp {
                        await auth.signUp(name: name, email: email.trimmed, password: password)
                    } else {
                        await auth.signIn(email: email.trimmed, password: password)
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    if auth.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text(isSignUp ? "Create account" : "Sign in")
                        Image(systemName: "arrow.right")
                    }
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!isValid || auth.isLoading)
            .padding(.top, 8)
        }
    }

    private func field<Content: View>(
        _ label: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.caption.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 20)
                content()
                    .foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Theme.surface,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            }
        }
    }

    private func banner(_ message: String, systemImage: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
            Text(message)
                .font(.footnote)
            Spacer(minLength: 0)
        }
        .foregroundStyle(color)
        .padding(14)
        .background(color.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
