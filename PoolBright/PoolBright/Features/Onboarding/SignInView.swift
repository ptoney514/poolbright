import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @Environment(AppState.self) private var appState
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: Theme.Spacing.xxl) {
                Spacer()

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

                Spacer()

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

                // Continue as Guest
                Button {
                    continueAsGuest()
                } label: {
                    Text("Continue as Guest")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .padding(.horizontal, Theme.Spacing.xl)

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

    private func handleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                return
            }

            guard let tokenData = credential.identityToken,
                  let identityToken = String(data: tokenData, encoding: .utf8) else {
                errorMessage = "Could not retrieve identity token. Please try again."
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

            Task {
                do {
                    try await AuthManager.shared.signInWithApple(
                        appleUserId: appleUserId,
                        identityToken: identityToken,
                        email: email,
                        displayName: displayName.isEmpty ? nil : displayName
                    )
                    HapticManager.notification(.success)
                    appState.hasAuthenticated = true
                } catch {
                    HapticManager.notification(.error)
                    errorMessage = "Sign in failed. Please try again."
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
        }
    }

    private func continueAsGuest() {
        AuthManager.shared.signInAsGuest()
        HapticManager.notification(.success)
        appState.hasAuthenticated = true
    }
}
