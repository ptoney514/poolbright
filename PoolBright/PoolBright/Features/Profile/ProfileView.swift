import SwiftUI

struct ProfileView: View {
    @Binding var themeVariant: ThemeVariant
    let onRequestSignIn: () -> Void
    let onUpgrade: () -> Void
    let onManageSubscription: () -> Void
    let onRestorePurchases: () -> Void
    let onSignOut: () -> Void
    let onDeleteAccount: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isDisplayNameFocused: Bool

    @State private var authManager = AuthManager.shared
    @State private var entitlementManager = EntitlementManager.shared
    @State private var displayNameDraft = ""
    @State private var isSavingDisplayName = false
    @State private var bannerMessage: String?
    @State private var bannerTone: BannerTone = .success
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                heroCard
                    .staggeredAppear(index: 0, appeared: appeared)

                if authManager.isAuthenticated {
                    identityCard
                        .staggeredAppear(index: 1, appeared: appeared)

                    membershipCard
                        .staggeredAppear(index: 2, appeared: appeared)

                    preferencesCard
                        .staggeredAppear(index: 3, appeared: appeared)

                    securityCard
                        .staggeredAppear(index: 4, appeared: appeared)
                } else {
                    guestModeCard
                        .staggeredAppear(index: 1, appeared: appeared)

                    preferencesCard
                        .staggeredAppear(index: 2, appeared: appeared)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 120)
        }
        .background(backgroundLayer.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            displayNameDraft = authManager.currentDisplayName ?? ""
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
        }
        .onChange(of: authManager.currentDisplayName) { _, newValue in
            guard !isDisplayNameFocused else { return }
            displayNameDraft = newValue ?? ""
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            Theme.Colors.adaptiveBackground(colorScheme)
            LinearGradient(
                colors: [
                    Theme.Colors.poolTeal.opacity(colorScheme == .dark ? 0.16 : 0.2),
                    .clear,
                    Theme.Colors.midnight.opacity(colorScheme == .dark ? 0.22 : 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .blur(radius: 14)
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .fill(Theme.Colors.headerGradient)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                        .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
                )

            Circle()
                .fill(.white.opacity(0.14))
                .frame(width: 148, height: 148)
                .offset(x: 84, y: -56)

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack(spacing: Theme.Spacing.sm) {
                    profileAvatar(size: 62)
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                        Text(authManager.currentDisplayName ?? "Pool Owner")
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)
                        Text(authManager.currentUserEmail ?? "Profile controls and account security")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(.white.opacity(0.88))
                    }
                }

                HStack(spacing: Theme.Spacing.xs) {
                    metricPill(
                        title: authManager.isGuestMode ? "Guest" : "Signed In",
                        icon: authManager.isGuestMode ? "person.crop.circle.badge.questionmark" : "checkmark.shield.fill"
                    )
                    metricPill(
                        title: accessTierLabel,
                        icon: accessTierIcon
                    )
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 198)
        .themed(shadow: Theme.Shadows.md)
    }

    private func profileAvatar(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.22))
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.4), lineWidth: 1)
                )

            Text(initials(from: authManager.currentDisplayName))
                .font(.system(size: size * 0.32, weight: .black, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }

    private func metricPill(title: String, icon: String) -> some View {
        HStack(spacing: Theme.Spacing.xxxs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(.white.opacity(0.16), in: Capsule())
    }

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Identity")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            TextField("Display name", text: $displayNameDraft)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused($isDisplayNameFocused)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.sm)
                .background(Theme.Colors.adaptiveBackground(colorScheme), in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

            Text("Email: \(authManager.currentUserEmail ?? "Not available")")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            if let bannerMessage {
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: bannerTone.icon)
                    Text(bannerMessage)
                        .font(Theme.Typography.caption)
                }
                .foregroundStyle(bannerTone.color)
                .padding(.horizontal, Theme.Spacing.sm)
                .padding(.vertical, Theme.Spacing.xs)
                .background(bannerTone.color.opacity(0.14), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
            }

            Button {
                saveDisplayName()
            } label: {
                HStack(spacing: Theme.Spacing.xs) {
                    if isSavingDisplayName {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text(isSavingDisplayName ? "Saving..." : "Save Display Name")
                }
                .font(Theme.Typography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.sm)
                .background(Theme.Colors.ctaGradient, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!canSaveDisplayName)
            .opacity(canSaveDisplayName ? 1 : 0.6)
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var guestModeCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Label("Guest Mode", systemImage: "person.crop.circle.badge.questionmark")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Create or sign in to an account to edit your profile name and sync your settings across devices.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Button {
                onRequestSignIn()
                HapticManager.impact(.light)
            } label: {
                Label("Sign In to Unlock Profile", systemImage: "person.badge.key.fill")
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

    private var membershipCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Membership")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: accessTierIcon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .frame(width: 34, height: 34)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text(accessTierLabel)
                        .font(Theme.Typography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    Text(accessTierDescription)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: Theme.Spacing.xs) {
                if entitlementManager.accessTier == .free {
                    actionButton(title: "Upgrade", icon: "sparkles", style: .filled) {
                        onUpgrade()
                    }
                } else if entitlementManager.hasStoreKitAccess {
                    actionButton(title: "Manage", icon: "creditcard", style: .filled) {
                        onManageSubscription()
                    }
                }

                actionButton(title: "Restore", icon: "arrow.clockwise", style: .outlined) {
                    onRestorePurchases()
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Experience")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Choose the visual language for your dashboard.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Picker(
                "Design Variant",
                selection: Binding(
                    get: { themeVariant },
                    set: { nextVariant in
                        themeVariant = nextVariant
                        HapticManager.selection()
                    }
                )
            ) {
                ForEach(ThemeVariant.allCases) { variant in
                    Text(variant.displayName).tag(variant)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var securityCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Security")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            actionButton(title: "Sign Out", icon: "arrow.right.square", style: .outlined) {
                onSignOut()
            }

            actionButton(title: "Delete Account", icon: "trash", style: .destructive) {
                onDeleteAccount()
            }

            Text("Deleting your account permanently removes cloud data.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var canSaveDisplayName: Bool {
        let trimmed = displayNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = (authManager.currentDisplayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return !isSavingDisplayName && trimmed.count >= 2 && trimmed != current
    }

    private var accessTierLabel: String {
        switch entitlementManager.accessTier {
        case .free:
            return "Free Plan"
        case .complimentary:
            return "Complimentary Pro"
        case .pro:
            return "Pro Active"
        }
    }

    private var accessTierDescription: String {
        switch entitlementManager.accessTier {
        case .free:
            return "Upgrade to unlock AI recommendations and advanced insights."
        case .complimentary:
            return "Your account has complimentary Pro access."
        case .pro:
            return "Full Pro features are currently enabled."
        }
    }

    private var accessTierIcon: String {
        switch entitlementManager.accessTier {
        case .free:
            return "sparkles"
        case .complimentary:
            return "gift.fill"
        case .pro:
            return "crown.fill"
        }
    }

    private func actionButton(
        title: String,
        icon: String,
        style: ActionButtonStyle,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
            HapticManager.impact(.light)
        } label: {
            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: icon)
                Text(title)
            }
            .font(Theme.Typography.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(style.foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.sm)
            .background(style.background, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                    .stroke(style.stroke, lineWidth: style.stroke == .clear ? 0 : 0.8)
            )
        }
        .buttonStyle(.plain)
    }

    private func saveDisplayName() {
        guard canSaveDisplayName else { return }

        let trimmed = displayNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isSavingDisplayName = true
        bannerMessage = nil

        Task {
            do {
                try await authManager.updateDisplayName(trimmed)
                await MainActor.run {
                    isSavingDisplayName = false
                    bannerTone = .success
                    bannerMessage = "Display name updated."
                    isDisplayNameFocused = false
                    HapticManager.notification(.success)
                }
            } catch {
                await MainActor.run {
                    isSavingDisplayName = false
                    bannerTone = .error
                    bannerMessage = AuthManager.shared.authError ?? "Could not update display name right now."
                    HapticManager.notification(.warning)
                }
            }
        }
    }

    private func initials(from displayName: String?) -> String {
        let trimmed = (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return "PB"
        }

        let parts = trimmed.split(separator: " ")
        if parts.count >= 2 {
            let first = parts[0].prefix(1)
            let second = parts[1].prefix(1)
            return "\(first)\(second)".uppercased()
        }

        return String(trimmed.prefix(2)).uppercased()
    }
}

private enum BannerTone {
    case success
    case error

    var color: Color {
        switch self {
        case .success:
            return Theme.Colors.success
        case .error:
            return Theme.Colors.error
        }
    }

    var icon: String {
        switch self {
        case .success:
            return "checkmark.circle.fill"
        case .error:
            return "exclamationmark.triangle.fill"
        }
    }
}

private enum ActionButtonStyle {
    case filled
    case outlined
    case destructive

    var foreground: Color {
        switch self {
        case .filled:
            return .white
        case .outlined:
            return Theme.Colors.poolTeal
        case .destructive:
            return Theme.Colors.error
        }
    }

    var background: some ShapeStyle {
        switch self {
        case .filled:
            return AnyShapeStyle(Theme.Colors.ctaGradient)
        case .outlined:
            return AnyShapeStyle(Theme.Colors.poolTeal.opacity(0.12))
        case .destructive:
            return AnyShapeStyle(Theme.Colors.error.opacity(0.12))
        }
    }

    var stroke: Color {
        switch self {
        case .filled:
            return .clear
        case .outlined:
            return Theme.Colors.poolTeal.opacity(0.35)
        case .destructive:
            return Theme.Colors.error.opacity(0.3)
        }
    }
}

#Preview {
    @Previewable @State var variant: ThemeVariant = .variantA

    return NavigationStack {
        ProfileView(
            themeVariant: $variant,
            onRequestSignIn: {},
            onUpgrade: {},
            onManageSubscription: {},
            onRestorePurchases: {},
            onSignOut: {},
            onDeleteAccount: {}
        )
    }
}
