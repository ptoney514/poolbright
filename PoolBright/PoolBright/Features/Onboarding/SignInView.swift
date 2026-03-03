import SwiftUI
import AuthenticationServices
import SwiftData

struct SignInView: View {
    let allowsGuestContinue: Bool
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var email = ""
    @State private var password = ""
    @State private var signUpDisplayName = ""
    @State private var isShowingEmailForm = false
    @State private var isSignUpMode = false

    init(allowsGuestContinue: Bool = true) {
        self.allowsGuestContinue = allowsGuestContinue
    }

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: Theme.Spacing.xxl) {
                    Spacer(minLength: 60)

                    // App branding
                    Image(systemName: "water.waves")
                        .font(.system(size: 72))
                        .foregroundStyle(Theme.Colors.ctaGradient)

                    VStack(spacing: Theme.Spacing.sm) {
                        Text("Welcome to PoolBright")
                            .font(Theme.Typography.largeTitle)
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .multilineTextAlignment(.center)

                        Text("Crystal-clear water starts with smart chemistry.")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(spacing: Theme.Spacing.xs) {
                        authFeaturePill(icon: "sparkles", text: "AI dosing guidance")
                        authFeaturePill(icon: "cloud.sun.fill", text: "Weather-aware strategy")
                        authFeaturePill(icon: "scope", text: "Guided SLAM missions")
                    }
                    .padding(.horizontal, Theme.Spacing.xl)

                    Spacer(minLength: 20)

                    // Error display
                    if let errorMessage {
                        Text(errorMessage)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.error)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Theme.Spacing.xl)
                    }

                    // Sign in with Apple
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        handleSignInResult(result)
                    }
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                    .padding(.horizontal, Theme.Spacing.xl)
                    .accessibilityLabel("Sign in with Apple")
                    .accessibilityHint("Uses your Apple account to sign in.")

                    // Sign in with Email
                    Button {
                        if reduceMotion {
                            isShowingEmailForm.toggle()
                            errorMessage = nil
                        } else {
                            withAnimation(Theme.Animations.snappy) {
                                isShowingEmailForm.toggle()
                                errorMessage = nil
                            }
                        }
                        if isShowingEmailForm {
                            ObservabilityService.shared.track("auth_email_form_opened")
                        }
                    } label: {
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "envelope.fill")
                            Text("Sign in with Email")
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Theme.Colors.poolTeal, in: RoundedRectangle(cornerRadius: Theme.Radii.md))
                    }
                    .padding(.horizontal, Theme.Spacing.xl)
                    .accessibilityHint("Shows email and password sign in fields.")

                    if isShowingEmailForm {
                        emailFormSection
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    if allowsGuestContinue {
                        Button {
                            continueAsGuest()
                        } label: {
                            Text("Continue as Guest")
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                        .padding(.bottom, Theme.Spacing.xxl)
                        .accessibilityHint("Continues without creating an account.")
                    }
                }
                .padding(.horizontal, Theme.Spacing.xl)
            }
            .scrollDismissesKeyboard(.interactively)

            // Loading overlay
            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.2)
            }
        }
    }

    // MARK: - Email Form

    private var emailFormSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            if isSignUpMode {
                TextField("Display Name", text: $signUpDisplayName)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .padding(Theme.Spacing.md)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                    .accessibilityLabel("Display name")
                    .accessibilityHint("Optional name shown on your account.")
            }

            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
                .padding(Theme.Spacing.md)
                .background(Color(uiColor: .secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                .accessibilityLabel("Email")
                .accessibilityHint("Enter your email address.")

            SecureField("Password", text: $password)
                .textContentType(isSignUpMode ? .newPassword : .password)
                .padding(Theme.Spacing.md)
                .background(Color(uiColor: .secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                .accessibilityLabel("Password")
                .accessibilityHint(isSignUpMode ? "Create a password with at least eight characters." : "Enter your account password.")

            Button {
                isSignUpMode ? handleEmailSignUp() : handleEmailLogin()
            } label: {
                Text(isSignUpMode ? "Create Account" : "Sign In")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.md)
                    .background(
                        Theme.Colors.ctaGradient,
                        in: RoundedRectangle(cornerRadius: Theme.Radii.md)
                    )
            }
            .disabled(isLoading)
            .accessibilityHint(isSignUpMode ? "Creates a new account with your email and password." : "Signs in with your email and password.")

            Button {
                if reduceMotion {
                    isSignUpMode.toggle()
                    errorMessage = nil
                } else {
                    withAnimation(Theme.Animations.snappy) {
                        isSignUpMode.toggle()
                        errorMessage = nil
                    }
                }
            } label: {
                Text(isSignUpMode ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.poolTeal)
            }
            .accessibilityHint(isSignUpMode ? "Switches to sign-in mode." : "Switches to account creation mode.")
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private func handleEmailLogin() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter your email and password."
            return
        }

        isLoading = true
        errorMessage = nil

        let previousUserId = AuthManager.shared.currentUserId

        Task {
            do {
                try await AuthManager.shared.login(email: trimmedEmail, password: password)
                await GuestDataMigrationService.shared.migrateGuestDataIfNeeded(
                    from: previousUserId,
                    to: AuthManager.shared.currentUserId,
                    modelContext: modelContext
                )
                await CloudHydrationService.shared.hydrateIfNeeded(
                    modelContext: modelContext,
                    userId: AuthManager.shared.currentUserId
                )
                HapticManager.notification(.success)
                appState.hasAuthenticated = true
            } catch {
                HapticManager.notification(.error)
                errorMessage = resolvedAuthError(
                    for: error,
                    fallback: "Sign in failed. Check your credentials and try again."
                )
            }
            isLoading = false
        }
    }

    private func handleEmailSignUp() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedName = signUpDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter your email and password."
            return
        }
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters."
            return
        }

        isLoading = true
        errorMessage = nil

        let previousUserId = AuthManager.shared.currentUserId

        Task {
            do {
                try await AuthManager.shared.signUp(
                    email: trimmedEmail,
                    password: password,
                    displayName: trimmedName.isEmpty ? nil : trimmedName
                )
                await GuestDataMigrationService.shared.migrateGuestDataIfNeeded(
                    from: previousUserId,
                    to: AuthManager.shared.currentUserId,
                    modelContext: modelContext
                )
                await CloudHydrationService.shared.hydrateIfNeeded(
                    modelContext: modelContext,
                    userId: AuthManager.shared.currentUserId
                )
                HapticManager.notification(.success)
                appState.hasAuthenticated = true
            } catch {
                HapticManager.notification(.error)
                errorMessage = resolvedAuthError(
                    for: error,
                    fallback: "Sign up failed. Please review your details and try again."
                )
            }
            isLoading = false
        }
    }

    private func handleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                ObservabilityService.shared.capture(
                    message: "Apple sign-in did not return expected credential type.",
                    level: .warning,
                    context: ["scope": "apple_signin_credential"]
                )
                return
            }

            guard let tokenData = credential.identityToken,
                  let identityToken = String(data: tokenData, encoding: .utf8) else {
                errorMessage = "Could not retrieve identity token. Please try again."
                ObservabilityService.shared.track(
                    AnalyticsEvent.authFailed,
                    properties: ["method": "apple", "mode": "signin"]
                )
                return
            }

            let appleUserId = credential.user
            let email = credential.email
            let fullName = credential.fullName
            let displayName = [fullName?.givenName, fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")

            isLoading = true
            errorMessage = nil

            let previousUserId = AuthManager.shared.currentUserId

            Task {
                do {
                    try await AuthManager.shared.signInWithApple(
                        appleUserId: appleUserId,
                        identityToken: identityToken,
                        email: email,
                        displayName: displayName.isEmpty ? nil : displayName
                    )
                    await GuestDataMigrationService.shared.migrateGuestDataIfNeeded(
                        from: previousUserId,
                        to: AuthManager.shared.currentUserId,
                        modelContext: modelContext
                    )
                    await CloudHydrationService.shared.hydrateIfNeeded(
                        modelContext: modelContext,
                        userId: AuthManager.shared.currentUserId
                    )
                    HapticManager.notification(.success)
                    appState.hasAuthenticated = true
                } catch {
                    HapticManager.notification(.error)
                    errorMessage = resolvedAuthError(
                        for: error,
                        fallback: "Sign in failed. Please try again."
                    )
                    ObservabilityService.shared.capture(
                        error: error,
                        context: ["scope": "apple_signin_task"]
                    )
                }
                isLoading = false
            }

        case .failure(let error):
            // Ignore user cancellation
            if let authError = error as? ASAuthorizationError,
               authError.code == .canceled {
                return
            }
            errorMessage = "Sign in failed. Please try again."
            ObservabilityService.shared.track(
                AnalyticsEvent.authFailed,
                properties: ["method": "apple", "mode": "signin"]
            )
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "apple_signin_callback"]
            )
        }
    }

    private func continueAsGuest() {
        AuthManager.shared.signInAsGuest()
        HapticManager.notification(.success)
        appState.hasAuthenticated = true
    }

    private func authFeaturePill(icon: String, text: String) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
            Text(text)
                .font(Theme.Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.xs)
        .background(Theme.Colors.poolTeal.opacity(0.1), in: Capsule())
    }

    private func resolvedAuthError(for error: Error, fallback: String) -> String {
        if let authError = AuthManager.shared.authError?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !authError.isEmpty {
            return userFacingAuthCopy(from: authError, fallback: fallback)
        }

        if let apiError = error as? APIClient.APIError,
           let description = apiError.errorDescription?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !description.isEmpty {
            return userFacingAuthCopy(from: description, fallback: fallback)
        }

        let localized = error.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if localized.isEmpty {
            return fallback
        }
        return userFacingAuthCopy(from: localized, fallback: fallback)
    }

    private func userFacingAuthCopy(from raw: String, fallback: String) -> String {
        let lower = raw.lowercased()
        if lower.contains("could not resolve host")
            || lower.contains("cannot find host")
            || lower.contains("a server with the specified hostname could not be found")
            || lower.contains("network connection was lost")
            || lower.contains("could not connect to the server") {
            return "PoolBright sign-in service is temporarily unavailable. Update to the latest TestFlight build and try again in a moment."
        }
        if lower.contains("server error") {
            return "PoolBright sign-in service is currently unavailable. Please try again shortly."
        }
        return raw.isEmpty ? fallback : raw
    }
}
