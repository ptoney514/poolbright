import SwiftUI
import StoreKit

// MARK: - Paywall Context

enum PaywallContext {
    case homeAI
    case insights
    case mission
    case myPools

    var headline: String {
        switch self {
        case .homeAI:
            return "Unlock AI Insight"
        case .insights:
            return "Unlock Pro Insights"
        case .mission:
            return "Unlock Mission Coach"
        case .myPools:
            return "Upgrade to PoolBright Pro"
        }
    }

    var subheadline: String {
        switch self {
        case .homeAI:
            return "Get personalized AI guidance tied to your latest chemistry and weather context."
        case .insights:
            return "View advanced trend intelligence, weather-aware strategy, and mission snapshots."
        case .mission:
            return "Use the SLAM mission command workflow with guided checkpoints and coaching."
        case .myPools:
            return "Activate premium AI and advanced intelligence for every water body you manage."
        }
    }
}

struct PremiumPaywallView: View {
    let context: PaywallContext

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var isInviteCodeFocused: Bool
    @Environment(AuthManager.self) private var authManager
    @Environment(EntitlementManager.self) private var entitlementManager

    @State private var inviteCodeDraft = ""
    @State private var isPresentingOfferCodeRedemption = false
    @State private var isRedeemingInviteCode = false
    @State private var isRestoring = false
    @State private var purchaseStateMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    headerCard

                    premiumBenefitsCard

                    productStack

                    utilityActions

                    legalLinks
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
            .offerCodeRedemption(
                isPresented: $isPresentingOfferCodeRedemption,
                onCompletion: handleOfferCodeRedemption
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .task {
                if entitlementManager.products.isEmpty {
                    await entitlementManager.loadProducts()
                }
                await entitlementManager.refreshEntitlements()
            }
            .alert(
                "Access Update",
                isPresented: Binding(
                    get: { purchaseStateMessage != nil },
                    set: { if !$0 { purchaseStateMessage = nil } }
                )
            ) {
                Button("OK") {
                    purchaseStateMessage = nil
                }
            } message: {
                Text(purchaseStateMessage ?? "")
            }
        }
    }

    // MARK: - Sections

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text("POOLBRIGHT PRO")
                        .font(Theme.Typography.caption)
                        .fontWeight(.bold)
                        .tracking(1.0)
                        .foregroundStyle(.white.opacity(0.78))

                    Text(context.headline)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(.white)

                    Text(context.subheadline)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
            }

            if entitlementManager.hasProAccess {
                Label(proStatusLabel, systemImage: proStatusIcon)
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, Theme.Spacing.xs)
                    .background(.white.opacity(0.2), in: Capsule())

                if entitlementManager.accessTier == .complimentary,
                   let reason = entitlementManager.manualCompReason?.nonEmpty {
                    Text(reason)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .padding(Theme.Spacing.lg)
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
        .shadow(color: Theme.Colors.midnight.opacity(0.32), radius: 16, x: 0, y: 8)
    }

    private var premiumBenefitsCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("What you unlock")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            benefitRow(icon: "sparkles", title: "AI Chemistry Coach", subtitle: "Smarter recommendations that adapt to your test history.")
            benefitRow(icon: "chart.line.uptrend.xyaxis", title: "Advanced Insights", subtitle: "Deeper trends and stability scoring across testing windows.")
            benefitRow(icon: "scope", title: "Mission Workflows", subtitle: "Guided SLAM checkpoints and collaborative readiness features.")
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var productStack: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Choose your plan")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            if entitlementManager.isLoadingProducts && entitlementManager.products.isEmpty {
                HStack(spacing: Theme.Spacing.sm) {
                    ProgressView()
                    Text("Loading plans...")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            } else if sortedProducts.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Plans unavailable")
                        .font(Theme.Typography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Text("We couldn't load subscription products right now. Check your App Store account and try again.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                    Button {
                        Task {
                            await entitlementManager.loadProducts()
                        }
                    } label: {
                        Text("Retry")
                            .font(Theme.Typography.footnote)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.xs)
                            .background(Theme.Colors.ctaGradient, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            } else {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(sortedProducts, id: \.id) { product in
                        PaywallProductRow(
                            product: product,
                            isActive: entitlementManager.activeProductIDs.contains(product.id),
                            isRecommended: isRecommended(product),
                            onSelect: {
                                Task {
                                    await purchase(product)
                                }
                            }
                        )
                    }
                }
            }

            if let error = entitlementManager.lastErrorMessage {
                Text(error)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.warning)
            }
        }
    }

    private var utilityActions: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            if !entitlementManager.hasProAccess {
                inviteCodeCard
            }

            Button {
                Task {
                    await restorePurchases()
                }
            } label: {
                HStack {
                    if isRestoring {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise.circle")
                    }
                    Text(isRestoring ? "Restoring..." : "Restore Purchases")
                        .fontWeight(.semibold)
                    Spacer()
                }
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            }
            .buttonStyle(.plain)
            .disabled(isRestoring)

            Button {
                redeemOfferCode()
            } label: {
                HStack {
                    Image(systemName: "ticket.fill")
                    Text("Redeem Apple Offer Code")
                        .fontWeight(.semibold)
                    Spacer()
                }
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            }
            .buttonStyle(.plain)

            if entitlementManager.hasStoreKitAccess {
                Button {
                    openSubscriptions()
                } label: {
                    HStack {
                        Image(systemName: "creditcard")
                        Text("Manage Subscription")
                            .fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                    }
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    .padding(Theme.Spacing.md)
                    .adaptiveCardStyle(colorScheme)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var inviteCodeCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Label("Tester / Support Invite", systemImage: "gift.fill")
                .font(Theme.Typography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            if authManager.isAuthenticated && !authManager.isGuestMode {
                Text("Enter your invite code to unlock complimentary Pro on this account.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                TextField("Invite code", text: $inviteCodeDraft)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .keyboardType(.numberPad)
                    .focused($isInviteCodeFocused)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(
                        Theme.Colors.adaptiveBackground(colorScheme),
                        in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                    )

                Button {
                    Task {
                        await redeemInviteCode()
                    }
                } label: {
                    HStack {
                        if isRedeemingInviteCode {
                            ProgressView()
                        } else {
                            Image(systemName: "gift.circle.fill")
                        }
                        Text(isRedeemingInviteCode ? "Redeeming..." : "Redeem Invite Code")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(.white)
                    .padding(Theme.Spacing.md)
                    .background(
                        Theme.Colors.ctaGradient,
                        in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canRedeemInviteCode)
                .opacity(canRedeemInviteCode ? 1 : 0.6)
            } else {
                Text("Sign in to a PoolBright account first, then enter your invite code here.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var legalLinks: some View {
        HStack(spacing: Theme.Spacing.md) {
            Button("Privacy") {
                openPolicy(path: "privacy")
            }
            .font(Theme.Typography.caption)
            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Button("Terms") {
                openPolicy(path: "terms")
            }
            .font(Theme.Typography.caption)
            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Spacer()
        }
    }

    private func benefitRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(title)
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                Text(subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            Spacer()
        }
    }

    // MARK: - Actions

    private var sortedProducts: [Product] {
        entitlementManager.products.sorted { lhs, rhs in
            productPriority(lhs) < productPriority(rhs)
        }
    }

    private func productPriority(_ product: Product) -> Int {
        guard let subscription = product.subscription else { return 50 }

        switch subscription.subscriptionPeriod.unit {
        case .year:
            return 0
        case .month:
            return 1
        case .week:
            return 2
        case .day:
            return 3
        @unknown default:
            return 9
        }
    }

    private func isRecommended(_ product: Product) -> Bool {
        guard let subscription = product.subscription else { return false }
        return subscription.subscriptionPeriod.unit == .year
    }

    private func purchase(_ product: Product) async {
        do {
            let result = try await entitlementManager.purchase(product)
            switch result {
            case .success:
                HapticManager.notification(.success)
                purchaseStateMessage = "Pro is active. Premium features are now unlocked."
                dismiss()
            case .pending:
                purchaseStateMessage = "Purchase is pending approval. We'll unlock Pro as soon as Apple confirms it."
            case .userCancelled:
                break
            @unknown default:
                purchaseStateMessage = "Purchase status is unknown. Please try again."
            }
        } catch {
            HapticManager.notification(.error)
            purchaseStateMessage = error.localizedDescription
        }
    }

    private func restorePurchases() async {
        guard !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }

        do {
            try await entitlementManager.restorePurchases()
            HapticManager.notification(.success)

            if entitlementManager.hasStoreKitAccess {
                purchaseStateMessage = "Purchases restored successfully. Pro is active."
                dismiss()
            } else if entitlementManager.accessTier == .complimentary {
                purchaseStateMessage = "Complimentary Pro access is already active on this account."
            } else {
                purchaseStateMessage = "No active subscriptions were found for this Apple ID."
            }
        } catch {
            HapticManager.notification(.error)
            purchaseStateMessage = "Could not restore purchases. Please try again."
        }
    }

    private func openSubscriptions() {
        guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else { return }
        openURL(url)
    }

    private func redeemOfferCode() {
        isPresentingOfferCodeRedemption = true
    }

    private var canRedeemInviteCode: Bool {
        authManager.isAuthenticated &&
        !authManager.isGuestMode &&
        !inviteCodeDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isRedeemingInviteCode
    }

    @MainActor
    private func redeemInviteCode() async {
        guard canRedeemInviteCode else {
            purchaseStateMessage = "Sign in and enter your invite code to unlock complimentary Pro."
            return
        }

        let code = inviteCodeDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isRedeemingInviteCode = true
        defer { isRedeemingInviteCode = false }

        do {
            try await authManager.redeemInviteCode(code)
            HapticManager.notification(.success)
            inviteCodeDraft = ""
            isInviteCodeFocused = false
            purchaseStateMessage = "Complimentary Pro is now active on this account."
        } catch {
            HapticManager.notification(.error)
            purchaseStateMessage = AuthManager.shared.authError ?? error.localizedDescription
        }
    }

    private func openPolicy(path: String) {
        guard let url = URL(string: "https://poolbright.app/\(path)") else { return }
        openURL(url)
    }

    @MainActor
    private func handleOfferCodeRedemption(_ result: Result<Void, Error>) {
        switch result {
        case .success:
            purchaseStateMessage = "Offer code sheet closed. We'll unlock Pro as soon as Apple confirms the redemption."
            Task {
                await entitlementManager.refreshEntitlements()
            }
        case .failure(let error):
            purchaseStateMessage = error.localizedDescription
        }
    }

    private var proStatusLabel: String {
        switch entitlementManager.accessTier {
        case .pro:
            return "Pro is active on this Apple ID"
        case .complimentary:
            return "Complimentary Pro access is active"
        case .free:
            return "Free plan active"
        }
    }

    private var proStatusIcon: String {
        switch entitlementManager.accessTier {
        case .pro:
            return "checkmark.seal.fill"
        case .complimentary:
            return "gift.fill"
        case .free:
            return "sparkles"
        }
    }
}

struct PremiumFeatureLockCard: View {
    let title: String
    let subtitle: String
    let buttonTitle: String
    let icon: String
    var action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .frame(width: 34, height: 34)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text(title)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Text(subtitle)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Text("PRO")
                    .font(Theme.Typography.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(Theme.Colors.poolTeal.opacity(0.14), in: Capsule())
            }

            Button {
                HapticManager.impact(.light)
                action()
            } label: {
                Text(buttonTitle)
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.ctaGradient, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }
}

private struct PaywallProductRow: View {
    let product: Product
    let isActive: Bool
    let isRecommended: Bool
    let onSelect: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    Text(product.displayName)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Spacer()

                    if isRecommended {
                        Text("Best Value")
                            .font(Theme.Typography.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, Theme.Spacing.xs)
                            .padding(.vertical, Theme.Spacing.xxxs)
                            .background(Theme.Colors.poolTeal, in: Capsule())
                    } else if isActive {
                        Text("Active")
                            .font(Theme.Typography.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, Theme.Spacing.xs)
                            .padding(.vertical, Theme.Spacing.xxxs)
                            .background(Theme.Colors.success, in: Capsule())
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                    Text(product.displayPrice)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    if let subscription = product.subscription {
                        Text(subscription.subscriptionPeriod.debugLabel)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    }
                }

                if let description = product.description.nonEmpty {
                    Text(description)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .lineLimit(2)
                }
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
        .buttonStyle(.plain)
        .disabled(isActive)
    }
}

private extension Product.SubscriptionPeriod {
    var debugLabel: String {
        switch unit {
        case .day:
            return value == 1 ? "per day" : "every \(value) days"
        case .week:
            return value == 1 ? "per week" : "every \(value) weeks"
        case .month:
            return value == 1 ? "per month" : "every \(value) months"
        case .year:
            return value == 1 ? "per year" : "every \(value) years"
        @unknown default:
            return "subscription"
        }
    }
}

private extension String {
    var nonEmpty: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}

#Preview {
    PremiumPaywallView(context: .myPools)
        .environment(AuthManager.shared)
        .environment(EntitlementManager.shared)
}
