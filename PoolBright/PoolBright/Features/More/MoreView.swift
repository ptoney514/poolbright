import SwiftUI

struct MoreView: View {
    @Bindable var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(EntitlementManager.self) private var entitlementManager
    @State private var showingPaywall = false
    @State private var showingAuthSheet = false
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header
                    .staggeredAppear(index: 0, appeared: appeared)

                myPoolsLink
                    .staggeredAppear(index: 1, appeared: appeared)

                proSection
                    .staggeredAppear(index: 2, appeared: appeared)

                if AuthManager.shared.isGuestMode {
                    guestSignInCard
                        .staggeredAppear(index: 3, appeared: appeared)
                }

                profileLink
                    .staggeredAppear(index: AuthManager.shared.isGuestMode ? 4 : 3, appeared: appeared)

                aboutSection
                    .staggeredAppear(index: AuthManager.shared.isGuestMode ? 5 : 4, appeared: appeared)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 40)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView(context: .myPools)
        }
        .sheet(isPresented: $showingAuthSheet) {
            SignInView(allowsGuestContinue: false)
        }
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("More")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Pools, account, and settings")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
        }
        .padding(.top, Theme.Spacing.sm)
    }

    // MARK: - My Pools

    private var myPoolsLink: some View {
        NavigationLink {
            MyPoolsView(appState: appState)
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: "square.stack.3d.down.forward.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .frame(width: 38, height: 38)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("My Pools")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    Text("Manage water bodies and automation")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Pro Section

    private var proSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: tierIcon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .frame(width: 34, height: 34)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("PoolBright Pro")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    Text(tierDescription)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer()

                Text(tierLabel)
                    .font(Theme.Typography.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: Capsule())
            }

            if entitlementManager.accessTier == .free {
                Button {
                    showingPaywall = true
                    HapticManager.impact(.light)
                } label: {
                    Text("Upgrade to Pro")
                        .font(Theme.Typography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.Spacing.sm)
                        .background(Theme.Colors.ctaGradient, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Guest Sign In

    private var guestSignInCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Label("Guest Mode", systemImage: "person.crop.circle.badge.questionmark")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Sign in to sync your data across devices and protect your pool history.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Button {
                showingAuthSheet = true
                HapticManager.impact(.light)
            } label: {
                Text("Sign In / Sign Up")
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.ctaGradient, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Profile

    private var profileLink: some View {
        NavigationLink {
            ProfileView(
                onRequestSignIn: { showingAuthSheet = true },
                onUpgrade: { showingPaywall = true },
                onManageSubscription: { openSubscriptions() },
                onRestorePurchases: { Task { try? await EntitlementManager.shared.restorePurchases() } },
                onSignOut: { signOut() },
                onDeleteAccount: { deleteAccount() }
            )
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .frame(width: 38, height: 38)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("Profile & Account")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    Text(AuthManager.shared.currentUserEmail ?? "Manage your account")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
        .buttonStyle(.plain)
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("About")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            HStack {
                Text("Version")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Helpers

    private var tierIcon: String {
        switch entitlementManager.accessTier {
        case .free: "sparkles"
        case .complimentary: "gift.fill"
        case .pro: "crown.fill"
        }
    }

    private var tierLabel: String {
        switch entitlementManager.accessTier {
        case .free: "Free"
        case .complimentary: "Complimentary"
        case .pro: "Pro"
        }
    }

    private var tierDescription: String {
        switch entitlementManager.accessTier {
        case .free: "Upgrade for AI coaching, weather automation, and advanced insights."
        case .complimentary: "You have complimentary Pro access."
        case .pro: "All Pro features are active."
        }
    }

    private func openSubscriptions() {
        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
            UIApplication.shared.open(url)
        }
    }

    private func signOut() {
        Task {
            await AuthManager.shared.signOut()
            appState.currentPool = nil
            appState.hasAuthenticated = false
        }
    }

    private func deleteAccount() {
        Task {
            try? await AuthManager.shared.deleteAccount()
            appState.currentPool = nil
            appState.hasAuthenticated = false
            appState.hasCompletedOnboarding = false
        }
    }
}
