import SwiftUI

struct AuthEntryView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var showingAuthSheet = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    heroCard
                        .staggeredAppear(index: 0, appeared: appeared)

                    valueCard
                        .staggeredAppear(index: 1, appeared: appeared)

                    actionRow
                        .staggeredAppear(index: 2, appeared: appeared)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.xxl)
                .padding(.bottom, Theme.Spacing.xxl)
            }
        }
        .sheet(isPresented: $showingAuthSheet) {
            SignInView(allowsGuestContinue: false)
        }
        .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                showingAuthSheet = false
            }
        }
        .onAppear {
            ObservabilityService.shared.track("auth_entry_viewed")
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("POOLBRIGHT")
                .font(Theme.Typography.caption)
                .fontWeight(.bold)
                .tracking(1)
                .foregroundStyle(.white.opacity(0.82))

            Text("Start Fast.\nStay Precise.")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(.white)

            Text("Run test logging, get dosage actions, and keep your local history immediately.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Theme.Colors.midnight, Theme.Colors.blueDepth, Theme.Colors.azure],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous)
                .stroke(Theme.Colors.glassStroke.opacity(0.82), lineWidth: 0.8)
        )
    }

    private var valueCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            valueRow(title: "Free", detail: "Test logging, basic dosing, local history", icon: "checkmark.circle.fill")
            valueRow(title: "Pro", detail: "AI guidance, Weather automation, SLAM mission coach, cloud sync", icon: "sparkles")
            valueRow(title: "Invite Access", detail: "Manual complimentary access for testers and family", icon: "gift.fill")
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(.light)
    }

    private func valueRow(title: String, detail: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 24, height: 24)
                .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(title)
                    .font(Theme.Typography.footnote)
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text(detail)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            Spacer(minLength: 0)
        }
    }

    private var actionRow: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Button {
                HapticManager.impact(.light)
                continueAsGuest()
            } label: {
                Text("Try as Guest")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.md)
                    .background(Theme.Colors.card, in: RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                            .stroke(Theme.Colors.poolTeal.opacity(0.28), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("try_as_guest_button")
            .accessibilityHint("Continues without creating an account.")

            Button {
                HapticManager.impact(.light)
                ObservabilityService.shared.track("auth_sheet_opened", properties: ["source": "auth_entry"])
                showingAuthSheet = true
            } label: {
                Text("Sign In / Create Account")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.md)
                    .background(Theme.Colors.ctaGradient, in: RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("sign_in_button")
            .accessibilityHint("Opens sign in and account creation options.")
        }
    }

    private func continueAsGuest() {
        AuthManager.shared.signInAsGuest()
        HapticManager.notification(.success)
        appState.hasAuthenticated = true
    }
}
