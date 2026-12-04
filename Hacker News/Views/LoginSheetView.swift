import SwiftUI

struct LoginSheetView: View {
    var authManager: HNAuthManager
    var textScale: Double = 1.0
    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var password = ""
    @State private var newUsername = ""
    @State private var newPassword = ""
    @State private var showingForgotPassword = false
    @State private var resetUsername = ""
    @State private var creating = false
    @Environment(\.appStyle) private var style

    var body: some View {
        if style == .obsidian { obsidianBody } else { classicBody }
    }

    // MARK: - Obsidian

    private var obsidianBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(showingForgotPassword ? "reset" : (creating ? "create" : "log in"))
                    .font(Obsidian.serif(30, .light))
                    .foregroundStyle(Obsidian.text)
                    .contentTransition(.interpolate)
                Spacer()
                TextAction(title: "close") { dismiss() }
                    .keyboardShortcut(.escape, modifiers: [])
            }
            .padding(.bottom, 22)

            if showingForgotPassword {
                Text("we’ll send a reset link to the email on your account.")
                    .font(Obsidian.ui(12.5)).foregroundStyle(Obsidian.text2)
                    .padding(.bottom, 18)
                ObsidianField(title: "username", text: $resetUsername)
                if authManager.resetSuccess {
                    note("reset email sent. check your inbox.", Obsidian.link)
                }
                if let e = authManager.resetError { note(e, Obsidian.accent) }
                HStack(spacing: 18) {
                    ObsidianPill(title: "send reset email", enabled: !resetUsername.isEmpty && !authManager.isResettingPassword) {
                        Task { await authManager.resetPassword(username: resetUsername) }
                    }
                    .keyboardShortcut(.return, modifiers: [])
                    TextAction(title: "back") {
                        withAnimation(Obsidian.quick) {
                            showingForgotPassword = false
                            authManager.resetError = nil
                            authManager.resetSuccess = false
                        }
                    }
                }
                .padding(.top, 22)
            } else {
                HStack(spacing: 18) {
                    TextAction(title: "log in", active: !creating) { withAnimation(Obsidian.quick) { creating = false } }
                    TextAction(title: "create account", active: creating) { withAnimation(Obsidian.quick) { creating = true } }
                }
                .padding(.bottom, 20)

                VStack(alignment: .leading, spacing: 18) {
                    if creating {
                        ObsidianField(title: "username", text: $newUsername)
                        ObsidianField(title: "password", text: $newPassword, secure: true)
                    } else {
                        ObsidianField(title: "username", text: $username)
                        ObsidianField(title: "password", text: $password, secure: true)
                    }
                }
                .id(creating)
                .transition(.opacity)

                if let e = authManager.loginError { note(e, Obsidian.accent) }

                HStack(spacing: 18) {
                    if creating {
                        ObsidianPill(title: "create account", enabled: !newUsername.isEmpty && !newPassword.isEmpty && !authManager.isLoggingIn) {
                            Task { await authManager.createAccount(username: newUsername, password: newPassword) }
                        }
                        .keyboardShortcut(.return, modifiers: [])
                    } else {
                        ObsidianPill(title: "log in", enabled: !username.isEmpty && !password.isEmpty && !authManager.isLoggingIn) {
                            Task { await authManager.login(username: username, password: password) }
                        }
                        .keyboardShortcut(.return, modifiers: [])
                        TextAction(title: "forgot password") {
                            resetUsername = username
                            withAnimation(Obsidian.quick) { showingForgotPassword = true }
                        }
                    }
                    if authManager.isLoggingIn {
                        Text("…").font(Obsidian.mono(12)).foregroundStyle(Obsidian.text3)
                    }
                }
                .padding(.top, 24)
            }
        }
        .padding(30)
        .frame(width: 380)
        .background(Obsidian.panel)
        .preferredColorScheme(.dark)
        .tint(Obsidian.text)
        .animation(Obsidian.quick, value: creating)
        .animation(Obsidian.quick, value: showingForgotPassword)
        .disabled(authManager.isLoggingIn)
        .onChange(of: authManager.isLoggedIn) {
            if authManager.isLoggedIn { dismiss() }
        }
    }

    private func note(_ text: String, _ color: Color) -> some View {
        Text(text).font(Obsidian.mono(10.5)).foregroundStyle(color).padding(.top, 14)
    }

    // MARK: - Classic

    private var classicBody: some View {
        VStack(spacing: 16) {
            if showingForgotPassword {
                forgotPasswordView
            } else {
                loginAndCreateAccountView
            }
        }
        .font(.system(size: 13 * textScale))
        .padding(24)
        .frame(width: 340)
        .disabled(authManager.isLoggingIn)
        .onChange(of: authManager.isLoggedIn) {
            if authManager.isLoggedIn {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var loginAndCreateAccountView: some View {
        // MARK: - Login Section
        Text("Login")
            .font(.headline)

        TextField("Username", text: $username)
            .textFieldStyle(.roundedBorder)

        SecureField("Password", text: $password)
            .textFieldStyle(.roundedBorder)

        Button("Log In") {
            Task {
                await authManager.login(username: username, password: password)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 1.0, green: 0.4, blue: 0.0))
        .keyboardShortcut(.return, modifiers: [])
        .disabled(username.isEmpty || password.isEmpty || authManager.isLoggingIn)

        Button("Forgot your password?") {
            resetUsername = username
            showingForgotPassword = true
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color(red: 1.0, green: 0.4, blue: 0.0))
        .font(.caption)

        Divider()

        // MARK: - Create Account Section
        Text("Create Account")
            .font(.headline)

        TextField("Username", text: $newUsername)
            .textFieldStyle(.roundedBorder)

        SecureField("Password", text: $newPassword)
            .textFieldStyle(.roundedBorder)

        Button("Create Account") {
            Task {
                await authManager.createAccount(username: newUsername, password: newPassword)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 1.0, green: 0.4, blue: 0.0))
        .disabled(newUsername.isEmpty || newPassword.isEmpty || authManager.isLoggingIn)

        if let error = authManager.loginError {
            Text(error)
                .foregroundStyle(.red)
                .font(.caption)
        }

        Button("Cancel", role: .cancel) {
            dismiss()
        }
        .keyboardShortcut(.escape, modifiers: [])
    }

    @ViewBuilder
    private var forgotPasswordView: some View {
        Text("Reset Password")
            .font(.headline)

        Text("Enter your username and we'll send a password reset email to the address on your account.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

        TextField("Username", text: $resetUsername)
            .textFieldStyle(.roundedBorder)

        Button("Send Reset Email") {
            Task {
                await authManager.resetPassword(username: resetUsername)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 1.0, green: 0.4, blue: 0.0))
        .keyboardShortcut(.return, modifiers: [])
        .disabled(resetUsername.isEmpty || authManager.isResettingPassword)

        if authManager.resetSuccess {
            Text("Password reset email sent. Check your inbox.")
                .foregroundStyle(.green)
                .font(.caption)
        }

        if let error = authManager.resetError {
            Text(error)
                .foregroundStyle(.red)
                .font(.caption)
        }

        Button("Back to Login") {
            showingForgotPassword = false
            authManager.resetError = nil
            authManager.resetSuccess = false
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color(red: 1.0, green: 0.4, blue: 0.0))
        .font(.caption)

        Button("Cancel", role: .cancel) {
            dismiss()
        }
        .keyboardShortcut(.escape, modifiers: [])
    }
}


struct ObsidianField: View {
    let title: String
    @Binding var text: String
    var secure = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(Obsidian.mono(9.5))
                .foregroundStyle(focused ? Obsidian.text2 : Obsidian.text3)
            Group {
                if secure { SecureField("", text: $text) } else { TextField("", text: $text) }
            }
            .textFieldStyle(.plain)
            .font(Obsidian.ui(15))
            .foregroundStyle(Obsidian.text)
            .focused($focused)
            .padding(.bottom, 6)
            .overlay(alignment: .bottom) {
                ZStack(alignment: .leading) {
                    Rectangle().fill(Obsidian.hair).frame(height: 0.5)
                    Rectangle().fill(Obsidian.text).frame(height: 1)
                        .scaleEffect(x: focused ? 1 : 0, anchor: .leading)
                }
            }
            .animation(.spring(duration: 0.45, bounce: 0), value: focused)
        }
    }
}

struct ObsidianPill: View {
    let title: String
    var enabled = true
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Obsidian.mono(11.5, .medium))
                .foregroundStyle(Obsidian.bg)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Capsule().fill(Obsidian.text))
                .scaleEffect(hover && enabled ? 1.03 : 1)
                .opacity(enabled ? 1 : 0.3)
                .animation(.spring(duration: 0.3, bounce: 0.25), value: hover)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .onHover { hover = $0 }
    }
}
