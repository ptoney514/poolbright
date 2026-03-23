import SwiftUI
import SwiftData
import UIKit

struct MyPoolsView: View {
    @Bindable var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pools: [Pool] = []
    @State private var selectedFilter: WaterBodyFilter = .all
    @State private var appeared = false
    @State private var sheetMode: WaterBodySheetMode?
    @State private var showingSignOutConfirmation = false
    @State private var showingDeleteAccountConfirmation = false
    @State private var showingAuthSheet = false
    @State private var showingPaywall = false
    @State private var isDeletingAccount = false
    @State private var deleteAccountError: String?
    @State private var restorePurchasesMessage: String?
    @State private var entitlementManager = EntitlementManager.shared
    @State private var weatherAutomationManager = WeatherAutomationManager.shared
    @State private var syncManager = SyncManager.shared
    @State private var networkMonitor = NetworkMonitor.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header
                    .staggeredAppear(index: 0, appeared: appeared)

                filterRow
                    .staggeredAppear(index: 1, appeared: appeared)

                if filteredPools.isEmpty {
                    emptyState
                        .staggeredAppear(index: 2, appeared: appeared)
                } else {
                    bodiesSection
                        .staggeredAppear(index: 2, appeared: appeared)

                    automationConceptCard
                        .staggeredAppear(index: 3, appeared: appeared)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 124)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $sheetMode) { mode in
            WaterBodyEditorSheet(appState: appState, editingPool: mode.editingPool, onSaved: refreshPools)
        }
        .sheet(isPresented: $showingAuthSheet) {
            SignInView(allowsGuestContinue: false)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView(context: .myPools)
        }
        .confirmationDialog(
            "Sign out of PoolBright?",
            isPresented: $showingSignOutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Sign Out", role: .destructive) {
                performSignOut()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your local data for this account will be removed from this device.")
        }
        .alert("Delete Your Account?", isPresented: $showingDeleteAccountConfirmation) {
            Button("Delete Account", role: .destructive) { performDeleteAccount() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete your account and all your pool data from our servers. This action cannot be undone.")
        }
        .alert("Deletion Failed", isPresented: Binding(
            get: { deleteAccountError != nil },
            set: { if !$0 { deleteAccountError = nil } }
        )) {
            Button("OK") { deleteAccountError = nil }
        } message: {
            Text(deleteAccountError ?? "")
        }
        .alert("Subscription Status", isPresented: Binding(
            get: { restorePurchasesMessage != nil },
            set: { if !$0 { restorePurchasesMessage = nil } }
        )) {
            Button("OK") { restorePurchasesMessage = nil }
        } message: {
            Text(restorePurchasesMessage ?? "")
        }
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
            refreshPools()
            syncManager.refreshSyncStatus(modelContext: modelContext)
            Task {
                await weatherAutomationManager.synchronizeAuthorizationStatus()
                await weatherAutomationManager.refreshAll(for: pools)
            }
        }
        .onChange(of: sheetMode) { _, newValue in
            if newValue == nil {
                refreshPools()
            }
        }
        .onChange(of: scenePhase) { _, newValue in
            guard newValue == .active else { return }
            syncManager.refreshSyncStatus(modelContext: modelContext)
            Task {
                await syncManager.syncPendingMutations(modelContext: modelContext)
                await weatherAutomationManager.refreshAll(for: pools)
            }
        }
        .onChange(of: networkMonitor.isConnected) { _, isConnected in
            syncManager.refreshSyncStatus(modelContext: modelContext)
            guard isConnected else { return }
            Task {
                await syncManager.syncPendingMutations(modelContext: modelContext)
            }
        }
        .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                showingAuthSheet = false
                refreshPools()
                syncManager.refreshSyncStatus(modelContext: modelContext)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("My Pools")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Text("Manage pools, spas, and shared chemistry routines")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer(minLength: 0)

                if AuthManager.shared.isGuestMode {
                    Button {
                        showingAuthSheet = true
                        HapticManager.impact(.light)
                    } label: {
                        HStack(spacing: Theme.Spacing.xxxs) {
                            Image(systemName: "person.badge.key.fill")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Sign In")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, Theme.Spacing.sm)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background(Theme.Colors.ctaGradient, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens sign in and account creation.")
                }

                NavigationLink {
                    ProfileView(
                        themeVariant: $appState.themeVariant,
                        onRequestSignIn: {
                            showingAuthSheet = true
                        },
                        onUpgrade: {
                            showingPaywall = true
                        },
                        onManageSubscription: {
                            openSubscriptions()
                        },
                        onRestorePurchases: {
                            restorePurchases()
                        },
                        onSignOut: {
                            showingSignOutConfirmation = true
                        },
                        onDeleteAccount: {
                            showingDeleteAccountConfirmation = true
                        }
                    )
                } label: {
                    ZStack {
                        Circle()
                            .fill(Theme.Colors.adaptiveCard(colorScheme))
                            .frame(width: 38, height: 38)
                            .overlay(
                                Circle()
                                    .stroke(Theme.Colors.cardStroke(colorScheme), lineWidth: 0.8)
                            )

                        Text(profileInitials)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("profile_button")
                .accessibilityLabel("Profile")
                .accessibilityHint("Opens profile, account, and subscription controls.")

                Button {
                    sheetMode = .create
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.Colors.onPrimaryButton)
                        .frame(width: 42, height: 42)
                        .background(Theme.Colors.ctaGradient, in: Circle())
                        .shadow(color: Theme.Colors.midnight.opacity(0.2), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("add_pool_button")
                .accessibilityLabel("Add water body")
                .accessibilityHint("Creates a new pool or spa profile.")
            }

            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: entitlementIconName)
                    .foregroundStyle(entitlementManager.hasProAccess ? Theme.Colors.success : Theme.Colors.poolTeal)
                Text(entitlementHeadline)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                Spacer()
                if entitlementManager.accessTier == .free {
                    Button {
                        showingPaywall = true
                    } label: {
                        Text("Upgrade")
                            .font(Theme.Typography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, Theme.Spacing.sm)
                            .padding(.vertical, Theme.Spacing.xs)
                            .background(Theme.Colors.ctaGradient, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .background(Theme.Colors.poolTeal.opacity(0.1), in: Capsule())

            variantStyleRow

            if pools.count == 1 {
                Text("Tip: Add your hot tub here so dosing logic stays tied to the right body.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, Theme.Spacing.xs)
                    .background(Theme.Colors.poolTeal.opacity(0.12), in: Capsule())
            }

            if AuthManager.shared.isGuestMode {
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .foregroundStyle(Theme.Colors.warning)
                    Text("Guest mode is active. Sign in to sync your pools and keep data across devices.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
                .padding(.horizontal, Theme.Spacing.sm)
                .padding(.vertical, Theme.Spacing.xs)
                .background(Theme.Colors.warning.opacity(0.12), in: Capsule())
            }

            if shouldShowSyncStatus {
                syncStatusBanner
            }
        }
    }

    private var profileInitials: String {
        let source = (AuthManager.shared.currentDisplayName ?? AuthManager.shared.currentUserEmail ?? "PB")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty else { return "PB" }

        let parts = source.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }

        return String(source.prefix(2)).uppercased()
    }

    private var variantStyleRow: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Label("Design", systemImage: "paintpalette.fill")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Spacer()

            Picker(
                "Design Variant",
                selection: Binding(
                    get: { appState.themeVariant },
                    set: { newValue in
                        appState.themeVariant = newValue
                        HapticManager.selection()
                    }
                )
            ) {
                ForEach(ThemeVariant.allCases) { variant in
                    Text(variant.shortLabel).tag(variant)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 126)
            .accessibilityLabel("Design variant")
            .accessibilityHint("Switches between style Variant A and Variant B.")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(Theme.Colors.adaptiveCard(colorScheme), in: Capsule())
        .overlay(
            Capsule()
                .stroke(Theme.Colors.cardStroke(colorScheme), lineWidth: 0.8)
        )
    }

    private var filterRow: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(WaterBodyFilter.allCases) { filter in
                Button {
                    if reduceMotion {
                        selectedFilter = filter
                    } else {
                        withAnimation(Theme.Animations.snappy) {
                            selectedFilter = filter
                        }
                    }
                } label: {
                    Text(filter.label)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(
                            selectedFilter == filter
                                ? Theme.Colors.selectedChipText
                                : Theme.Colors.adaptiveTextSecondary(colorScheme)
                        )
                        .padding(.horizontal, Theme.Spacing.sm)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background {
                            Capsule()
                                .fill(
                                    selectedFilter == filter
                                        ? AnyShapeStyle(Theme.Colors.ctaGradient)
                                        : AnyShapeStyle(Theme.Colors.chipSurface(colorScheme))
                                )
                                .overlay {
                                    Capsule()
                                        .stroke(Theme.Colors.chipStroke(colorScheme), lineWidth: selectedFilter == filter ? 0 : 0.8)
                                }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(filter.label)
                .accessibilityValue(selectedFilter == filter ? "Selected" : "Not selected")
            }
        }
    }

    // MARK: - Body Cards

    private var bodiesSection: some View {
        LazyVStack(spacing: Theme.Spacing.md) {
            ForEach(Array(filteredPools.enumerated()), id: \.element.id) { index, pool in
                waterBodyCard(pool)
                    .staggeredAppear(index: index, appeared: appeared)
            }
        }
    }

    private func waterBodyCard(_ pool: Pool) -> some View {
        let kind = WaterBodyKind(poolType: pool.poolType)
        let latest = pool.latestReading
        let status = latest?.dosageOutput?.status ?? .good
        let isActive = pool.id == appState.currentPool?.id

        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                Image(systemName: kind.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Theme.Colors.ctaGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text(pool.name)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Text("\(kind.displayLabel(poolType: pool.poolType)) • \(pool.volumeFormatted) • \(pool.sanitizer.label)")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer(minLength: 0)

                Text(statusLabel(for: status))
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(statusColor(for: status).opacity(0.18), in: Capsule())
                    .foregroundStyle(statusColor(for: status))
            }

            HStack(spacing: Theme.Spacing.md) {
                bodyMetric("FC", value: latest?.fc?.chemValue ?? "--")
                bodyMetric("pH", value: latest?.ph?.chemValue ?? "--")
                bodyMetric("Last Test", value: latest?.createdAt.timeAgoShort ?? "No tests")
            }

            HStack(spacing: Theme.Spacing.sm) {
                Button {
                    if reduceMotion {
                        appState.currentPool = pool
                    } else {
                        withAnimation(Theme.Animations.snappy) {
                            appState.currentPool = pool
                        }
                    }
                } label: {
                    Text(isActive ? "Active System" : "Set Active")
                        .font(Theme.Typography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background {
                            Capsule()
                                .fill(
                                    isActive
                                        ? AnyShapeStyle(Theme.Colors.success)
                                        : AnyShapeStyle(Theme.Colors.ctaGradient)
                                )
                        }
                }
                .buttonStyle(.plain)
                .disabled(isActive)
                .accessibilityHint("Marks \(pool.name) as the active water body.")

                Button {
                    sheetMode = .edit(pool)
                } label: {
                    Label("Edit", systemImage: "slider.horizontal.3")
                        .font(Theme.Typography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background(
                            Capsule()
                                .fill(Theme.Colors.adaptiveCard(colorScheme))
                        )
                        .overlay(
                            Capsule()
                                .stroke(Theme.Colors.adaptiveTextSecondary(colorScheme).opacity(0.2), lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens editor for \(pool.name).")

                Spacer(minLength: 0)

                if isActive {
                    Text("Used by Home, Test, and Insights")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(pool.name)
        .accessibilityValue("\(kind.displayLabel(poolType: pool.poolType)). Status \(statusLabel(for: status)).")
    }

    private func bodyMetric(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Text(value)
                .font(Theme.Typography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Sync Status

    private var shouldShowSyncStatus: Bool {
        guard AuthManager.shared.isAuthenticated, entitlementManager.hasAccess(to: .cloudSync) else {
            return false
        }
        if syncManager.deadLetterMutationCount > 0 { return true }
        if syncManager.pendingMutationCount > 0 { return true }
        if syncManager.isSyncing { return true }
        if !networkMonitor.isConnected, syncManager.pendingMutationCount > 0 { return true }
        if syncManager.lastSyncErrorMessage != nil { return true }
        return false
    }

    private var syncStatusBanner: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
            Image(systemName: syncStatusIconName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(syncStatusTint)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(syncStatusHeadline)
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                if let detail = syncStatusDetail {
                    Text(detail)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }

            Spacer(minLength: 0)

            if let actionLabel = syncStatusActionLabel {
                Button(actionLabel) {
                    Task {
                        if syncManager.deadLetterMutationCount > 0 {
                            await syncManager.retryDeadLetterMutations(modelContext: modelContext)
                        } else {
                            await syncManager.syncPendingMutations(modelContext: modelContext)
                        }
                    }
                }
                .buttonStyle(.plain)
                .font(Theme.Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(syncStatusTint)
                .disabled(!networkMonitor.isConnected || syncManager.isSyncing)
            }
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(syncStatusTint.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
    }

    private var syncStatusHeadline: String {
        if syncManager.deadLetterMutationCount > 0 {
            return "\(syncManager.deadLetterMutationCount) update\(syncManager.deadLetterMutationCount == 1 ? "" : "s") need attention"
        }
        if !networkMonitor.isConnected, syncManager.pendingMutationCount > 0 {
            return "Offline. \(syncManager.pendingMutationCount) update\(syncManager.pendingMutationCount == 1 ? "" : "s") queued"
        }
        if syncManager.isSyncing {
            let activeCount = max(syncManager.pendingMutationCount, 1)
            return "Syncing \(activeCount) queued update\(activeCount == 1 ? "" : "s")"
        }
        if let nextRetryDate = syncManager.nextRetryDate, syncManager.pendingMutationCount > 0 {
            let retryTime = nextRetryDate.formatted(date: .omitted, time: .shortened)
            return "Retrying \(syncManager.pendingMutationCount) update\(syncManager.pendingMutationCount == 1 ? "" : "s") at \(retryTime)"
        }
        return "\(syncManager.pendingMutationCount) update\(syncManager.pendingMutationCount == 1 ? "" : "s") queued for sync"
    }

    private var syncStatusDetail: String? {
        if let lastSyncErrorMessage = syncManager.lastSyncErrorMessage,
           !lastSyncErrorMessage.isEmpty {
            return lastSyncErrorMessage
        }
        if let lastSyncDate = syncManager.lastSyncDate {
            return "Last sync \(lastSyncDate.formatted(date: .omitted, time: .shortened))"
        }
        return nil
    }

    private var syncStatusActionLabel: String? {
        if syncManager.deadLetterMutationCount > 0 {
            return "Retry Failed"
        }
        if syncManager.pendingMutationCount > 0 {
            return "Sync Now"
        }
        return nil
    }

    private var syncStatusIconName: String {
        if syncManager.deadLetterMutationCount > 0 { return "exclamationmark.triangle.fill" }
        if !networkMonitor.isConnected, syncManager.pendingMutationCount > 0 { return "wifi.slash" }
        if syncManager.isSyncing { return "arrow.triangle.2.circlepath" }
        return "arrow.triangle.2.circlepath.circle.fill"
    }

    private var syncStatusTint: Color {
        if syncManager.deadLetterMutationCount > 0 { return Theme.Colors.warning }
        if !networkMonitor.isConnected, syncManager.pendingMutationCount > 0 { return Theme.Colors.warning }
        return Theme.Colors.poolTeal
    }

    // MARK: - Weather Automation

    @ViewBuilder
    private var automationConceptCard: some View {
        if let pool = automationTargetPool {
            if !entitlementManager.hasAccess(to: .weatherAutomation) {
                PremiumFeatureLockCard(
                    title: "Weather Automations are Pro",
                    subtitle: "Get rain, storm, and UV-triggered reminders with smart notification scheduling.",
                    buttonTitle: "Upgrade to Pro",
                    icon: "cloud.sun.bolt.fill"
                ) {
                    showingPaywall = true
                }
            } else {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    HStack(alignment: .center, spacing: Theme.Spacing.sm) {
                        Image(systemName: "cloud.sun.bolt.fill")
                            .foregroundStyle(.white)
                            .font(.title3)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.aiGradient, in: Circle())

                        VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                            Text("WeatherKit Automations")
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                            Text(pool.name)
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        }

                        Spacer(minLength: 0)

                        let settings = weatherAutomationManager.settings(for: pool.id)
                        let isLive = settings.hasEnabledRules
                        let badgeColor = isLive ? Theme.Colors.success : Theme.Colors.poolTeal

                        Text(isLive ? "Live" : "Off")
                            .font(Theme.Typography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(badgeColor)
                            .padding(.horizontal, Theme.Spacing.xs)
                            .padding(.vertical, Theme.Spacing.xxxs)
                            .background(badgeColor.opacity(0.14), in: Capsule())
                    }

                    Text("Queue smart reminders before rain, storms, and UV spikes for the active water body.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                    VStack(spacing: Theme.Spacing.xs) {
                        ForEach(WeatherAutomationRule.allCases) { rule in
                            weatherAutomationToggleRow(rule, pool: pool)
                        }
                    }

                    HStack(spacing: Theme.Spacing.xs) {
                        Button {
                            HapticManager.impact(.light)
                            Task {
                                await weatherAutomationManager.refresh(for: pool)
                            }
                        } label: {
                            Label("Check now", systemImage: "arrow.clockwise")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.Colors.poolTeal)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(Theme.Colors.poolTeal.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            HapticManager.impact(.light)
                            Task {
                                await weatherAutomationManager.sendTestNotification(for: pool)
                            }
                        } label: {
                            Label("Test alert", systemImage: "bell.badge.fill")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.Colors.poolTeal)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(Theme.Colors.poolTeal.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if let status = weatherAutomationManager.status(for: pool.id) {
                        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
                            Image(systemName: status.isError ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(status.isError ? Theme.Colors.warning : Theme.Colors.success)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                Text(status.message)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                                Text("Updated \(status.lastEvaluatedAt.formatted(date: .omitted, time: .shortened))")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme).opacity(0.8))
                            }
                        }
                        .padding(.top, Theme.Spacing.xxxs)
                    }

                    if weatherAutomationManager.authorizationStatus == .denied {
                        Button {
                            openNotificationSettings()
                        } label: {
                            Label("Open iOS Notification Settings", systemImage: "arrow.up.right.square")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.Colors.warning)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            }
        }
    }

    private var automationTargetPool: Pool? {
        if let current = appState.currentPool,
           pools.contains(where: { $0.id == current.id }) {
            return current
        }
        return filteredPools.first ?? pools.first
    }

    private func weatherAutomationToggleRow(_ rule: WeatherAutomationRule, pool: Pool) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: rule.icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 28, height: 28)
                .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(rule.title)
                    .font(Theme.Typography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                Text(rule.subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            Spacer(minLength: 0)

            Toggle("", isOn: Binding(
                get: {
                    weatherAutomationManager.settings(for: pool.id).isEnabled(rule)
                },
                set: { isEnabled in
                    Task {
                        await weatherAutomationManager.setRule(rule, enabled: isEnabled, for: pool)
                    }
                }
            ))
            .labelsHidden()
            .tint(Theme.Colors.poolTeal)
            .disabled(weatherAutomationManager.isSyncing(poolID: pool.id))
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(Theme.Colors.adaptiveBackground(colorScheme), in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
    }

    private func openNotificationSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(settingsURL)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: "square.stack.3d.down.forward")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(Theme.Colors.poolTeal)

            Text("No Water Bodies Yet")
                .font(Theme.Typography.title3)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Create your first pool profile, then add a hot tub or additional property when needed.")
                .font(Theme.Typography.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Button {
                sheetMode = .create
            } label: {
                Text("Start Setup")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.ctaGradient, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Creates your first water body profile.")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.xxl)
        .adaptiveCardStyle(colorScheme)
    }

    private var filteredPools: [Pool] {
        switch selectedFilter {
        case .all:
            pools
        case .pools:
            pools.filter { WaterBodyKind(poolType: $0.poolType) == .pool }
        case .spas:
            pools.filter { WaterBodyKind(poolType: $0.poolType) == .spa }
        }
    }

    private func statusLabel(for status: PoolStatus) -> String {
        switch status {
        case .good: "Stable"
        case .attention: "Watch"
        case .urgent: "Needs Action"
        }
    }

    private func statusColor(for status: PoolStatus) -> Color {
        switch status {
        case .good: Theme.Colors.success
        case .attention: Theme.Colors.warning
        case .urgent: Theme.Colors.error
        }
    }

    private func refreshPools() {
        let userId = AuthManager.shared.currentUserId
        let descriptor = FetchDescriptor<Pool>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let allPools = (try? modelContext.fetch(descriptor)) ?? []
        pools = allPools.filter { $0.userId == userId }
        ensureActivePoolSelection()
        syncManager.refreshSyncStatus(modelContext: modelContext)

        Task {
            await weatherAutomationManager.refreshAll(for: pools)
        }
    }

    private func performSignOut() {
        let userId = AuthManager.shared.currentUserId

        // Delete user's local pools (cascade removes readings/logs/notes)
        let descriptor = FetchDescriptor<Pool>()
        if let userPools = try? modelContext.fetch(descriptor) {
            let poolIDs = userPools
                .filter { $0.userId == userId }
                .map(\.id)
            weatherAutomationManager.clearAutomation(for: poolIDs)
            for pool in userPools where pool.userId == userId {
                modelContext.delete(pool)
            }
        }

        // Clear mutation records
        let mutationDescriptor = FetchDescriptor<MutationRecord>()
        if let mutations = try? modelContext.fetch(mutationDescriptor) {
            for mutation in mutations {
                modelContext.delete(mutation)
            }
        }

        try? modelContext.save()
        syncManager.refreshSyncStatus(modelContext: modelContext)

        // Clear widget data
        WidgetDataManager.clear()

        // Sign out through AuthManager
        AuthManager.shared.signOut()

        // Reset app state
        appState.currentPool = nil
        appState.hasAuthenticated = false
        appState.hasCompletedOnboarding = false
    }

    private func performDeleteAccount() {
        guard !isDeletingAccount else { return }
        isDeletingAccount = true
        let userId = AuthManager.shared.currentUserId

        Task {
            do {
                try await AuthManager.shared.deleteAccount()

                let descriptor = FetchDescriptor<Pool>()
                if let userPools = try? modelContext.fetch(descriptor) {
                    let poolIDs = userPools
                        .filter { $0.userId == userId }
                        .map(\.id)
                    weatherAutomationManager.clearAutomation(for: poolIDs)
                    for pool in userPools where pool.userId == userId {
                        modelContext.delete(pool)
                    }
                }
                let mutationDescriptor = FetchDescriptor<MutationRecord>()
                if let mutations = try? modelContext.fetch(mutationDescriptor) {
                    for mutation in mutations { modelContext.delete(mutation) }
                }
                try? modelContext.save()
                syncManager.refreshSyncStatus(modelContext: modelContext)
                WidgetDataManager.clear()

                appState.currentPool = nil
                appState.hasAuthenticated = false
                appState.hasCompletedOnboarding = false
            } catch {
                deleteAccountError = "Could not delete your account. Please check your connection and try again."
            }
            isDeletingAccount = false
        }
    }

    private func ensureActivePoolSelection() {
        if pools.isEmpty {
            appState.currentPool = nil
            return
        }

        if let current = appState.currentPool,
           pools.contains(where: { $0.id == current.id }) {
            return
        }

        appState.currentPool = pools.first
    }

    private func restorePurchases() {
        Task {
            do {
                try await entitlementManager.restorePurchases()
                if entitlementManager.hasStoreKitAccess {
                    restorePurchasesMessage = "Purchases restored successfully. Pro is active."
                } else if entitlementManager.accessTier == .complimentary {
                    restorePurchasesMessage = "Complimentary Pro access is active on your account."
                } else {
                    restorePurchasesMessage = "No active subscriptions were found for this Apple ID."
                }
            } catch {
                restorePurchasesMessage = "Could not restore purchases right now. Please try again."
            }
        }
    }

    private func openSubscriptions() {
        guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else { return }
        openURL(url)
    }

    private var entitlementHeadline: String {
        switch entitlementManager.accessTier {
        case .free:
            return "Free plan active. Upgrade to unlock AI + advanced insights."
        case .complimentary:
            return "Complimentary Pro access is active for this account."
        case .pro:
            return "PoolBright Pro is active."
        }
    }

    private var entitlementIconName: String {
        switch entitlementManager.accessTier {
        case .free:
            return "sparkles"
        case .complimentary:
            return "gift.fill"
        case .pro:
            return "crown.fill"
        }
    }
}

private enum WaterBodyFilter: String, CaseIterable, Identifiable {
    case all
    case pools
    case spas

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .pools: "Pools"
        case .spas: "Spas"
        }
    }
}

private enum WaterBodyKind: String, CaseIterable, Identifiable {
    case pool
    case spa

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pool: "Pool"
        case .spa: "Hot Tub / Spa"
        }
    }

    var icon: String {
        switch self {
        case .pool: "water.waves"
        case .spa: "drop.circle.fill"
        }
    }

    init(poolType: String) {
        let normalized = poolType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normalized.contains("spa") || normalized.contains("hot") {
            self = .spa
        } else {
            self = .pool
        }
    }

    func displayLabel(poolType: String) -> String {
        switch self {
        case .pool:
            return "Pool (\(PoolStructure(poolType: poolType).label))"
        case .spa:
            return label
        }
    }
}

private enum PoolStructure: String, CaseIterable, Identifiable {
    case inground
    case aboveground

    var id: String { rawValue }

    var label: String {
        switch self {
        case .inground: "In-Ground"
        case .aboveground: "Above-Ground"
        }
    }

    init(poolType: String) {
        let normalized = poolType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "aboveground":
            self = .aboveground
        default:
            self = .inground
        }
    }
}

private enum WaterBodySheetMode: Identifiable, Equatable {
    static func == (lhs: WaterBodySheetMode, rhs: WaterBodySheetMode) -> Bool {
        lhs.id == rhs.id
    }

    case create
    case edit(Pool)

    var id: String {
        switch self {
        case .create:
            return "create"
        case .edit(let pool):
            return pool.id.uuidString
        }
    }

    var editingPool: Pool? {
        switch self {
        case .create:
            return nil
        case .edit(let pool):
            return pool
        }
    }
}

private struct WaterBodyEditorSheet: View {
    @Bindable var appState: AppState
    let editingPool: Pool?
    var onSaved: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @State private var name: String
    @State private var selectedKind: WaterBodyKind
    @State private var selectedStructure: PoolStructure
    @State private var volumeText: String
    @State private var selectedSanitizer: SanitizerType
    @State private var locationZip: String
    @State private var locationCity: String
    @State private var locationState: String
    @State private var validationMessage: String?
    @State private var showingDeleteConfirmation = false
    @State private var isSaving = false

    private let geocodingService = GeocodingService.shared

    init(appState: AppState, editingPool: Pool?, onSaved: (() -> Void)? = nil) {
        self.appState = appState
        self.editingPool = editingPool
        self.onSaved = onSaved

        let initialPoolType = editingPool?.poolType ?? "inground"
        _name = State(initialValue: editingPool?.name ?? "")
        _selectedKind = State(initialValue: WaterBodyKind(poolType: initialPoolType))
        _selectedStructure = State(initialValue: PoolStructure(poolType: initialPoolType))
        _volumeText = State(initialValue: editingPool.map { "\($0.volumeGallons)" } ?? "")
        _selectedSanitizer = State(initialValue: editingPool?.sanitizer ?? .chlorine)
        _locationZip = State(initialValue: editingPool?.locationZip ?? "")
        _locationCity = State(initialValue: editingPool?.locationCity ?? "")
        _locationState = State(initialValue: editingPool?.locationState ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text(editingPool == nil ? "Add Water Body" : "Edit Water Body")
                            .font(Theme.Typography.title2)

                        Text("This uses real SwiftData records for Home, Test, and Insights.")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    }

                    bodyTypeSection

                    if selectedKind == .pool {
                        structureSection
                    }

                    nameSection
                    volumeSection
                    sanitizerSection
                    locationSection

                    if let validationMessage {
                        Text(validationMessage)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.error)
                            .padding(.top, Theme.Spacing.xs)
                    }

                    Button {
                        saveBody()
                    } label: {
                        Text(isSaving ? "Saving..." : (editingPool == nil ? "Create Water Body" : "Save Changes"))
                            .font(Theme.Typography.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Theme.Spacing.md)
                            .background(
                                Theme.Colors.ctaGradient,
                                in: RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)

                    if editingPool != nil {
                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            Text("Delete Water Body")
                                .font(Theme.Typography.subheadline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, Theme.Spacing.md)
                                .background(
                                    Theme.Colors.error.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                                )
                        }
                    }
                }
                .padding(Theme.Spacing.lg)
            }
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
            .navigationTitle(editingPool == nil ? "New Body" : "Edit Body")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Delete this water body and its test history?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Water Body", role: .destructive) {
                    deleteBody()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .presentationDetents([.large])
    }

    private var bodyTypeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Water Body Type")

            HStack(spacing: Theme.Spacing.sm) {
                bodyTypeOption(.pool, subtitle: "Standard or lap pools")
                bodyTypeOption(.spa, subtitle: "Hot tubs and connected spas")
            }
        }
    }

    private var structureSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Pool Structure")

            Picker("Pool Structure", selection: $selectedStructure) {
                ForEach(PoolStructure.allCases) { structure in
                    Text(structure.label).tag(structure)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Name")

            TextField("e.g. Backyard Pool", text: $name)
                .textInputAutocapitalization(.words)
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.adaptiveCard(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
        }
    }

    private var volumeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Volume (gallons)")

            TextField("e.g. \(selectedKind == .spa ? "650" : "15000")", text: $volumeText)
                .keyboardType(.numberPad)
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.adaptiveCard(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

            Text("Minimum \(minimumVolume.formatted()) gallons")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
        }
    }

    private var sanitizerSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Sanitizer")

            Picker("Sanitizer", selection: $selectedSanitizer) {
                ForEach(SanitizerType.allCases, id: \.self) { sanitizer in
                    Text(sanitizer.label).tag(sanitizer)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            fieldLabel("Location (optional)")

            TextField("Zip Code", text: $locationZip)
                .keyboardType(.numberPad)
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.adaptiveCard(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

            HStack(spacing: Theme.Spacing.md) {
                TextField("City", text: $locationCity)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.adaptiveCard(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

                TextField("State", text: $locationState)
                    .textInputAutocapitalization(.characters)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.adaptiveCard(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                    .frame(width: 96)
            }
        }
    }

    private func bodyTypeOption(_ kind: WaterBodyKind, subtitle: String) -> some View {
        Button {
            withAnimation(Theme.Animations.snappy) {
                selectedKind = kind
            }
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: kind.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 30)
                    .foregroundStyle(Theme.Colors.poolTeal)

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text(kind.label)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    Text(subtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                Spacer()

                Image(systemName: selectedKind == kind ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selectedKind == kind ? Theme.Colors.poolTeal : Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .padding(Theme.Spacing.md)
            .background(
                Theme.Colors.adaptiveCard(colorScheme),
                in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(Theme.Typography.footnote)
            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
    }

    private var minimumVolume: Int {
        selectedKind == .spa ? 100 : 500
    }

    private var volumeGallons: Int {
        Int(volumeText.filter { $0.isNumber }) ?? 0
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedZip: String {
        locationZip.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedCity: String {
        locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedState: String {
        locationState.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private var resolvedPoolType: String {
        switch selectedKind {
        case .pool:
            return selectedStructure.rawValue
        case .spa:
            return "spa"
        }
    }

    private func saveBody() {
        guard !isSaving else { return }

        guard !trimmedName.isEmpty else {
            validationMessage = "Enter a name for this water body."
            return
        }

        guard volumeGallons >= minimumVolume else {
            validationMessage = "Enter at least \(minimumVolume.formatted()) gallons."
            return
        }

        guard volumeGallons <= 100_000 else {
            validationMessage = "Maximum supported volume is 100,000 gallons."
            return
        }

        validationMessage = nil
        isSaving = true

        Task {
            let hasLocationInput = !trimmedZip.isEmpty || !trimmedCity.isEmpty || !trimmedState.isEmpty
            let geocoded = hasLocationInput
                ? await geocodingService.geocode(zip: trimmedZip, city: trimmedCity, state: trimmedState)
                : nil

            if let editingPool {
                editingPool.name = trimmedName
                editingPool.volumeGallons = volumeGallons
                editingPool.poolType = resolvedPoolType
                editingPool.sanitizerType = selectedSanitizer.rawValue
                editingPool.locationZip = trimmedZip
                editingPool.locationCity = trimmedCity
                editingPool.locationState = trimmedState

                if let geocoded {
                    editingPool.locationLat = geocoded.latitude
                    editingPool.locationLon = geocoded.longitude
                } else if hasLocationInput {
                    editingPool.locationLat = nil
                    editingPool.locationLon = nil
                    validationMessage = "Location couldn't be verified yet. Saved without live weather coordinates."
                } else {
                    editingPool.locationLat = nil
                    editingPool.locationLon = nil
                }

                editingPool.updatedAt = Date()

                if appState.currentPool?.id == editingPool.id {
                    appState.currentPool = editingPool
                }

                if AuthManager.shared.isAuthenticated,
                   EntitlementManager.shared.hasAccess(to: .cloudSync) {
                    if let serverPoolId = editingPool.serverId, !serverPoolId.isEmpty {
                        let updateRequest = UpdatePoolRequest(
                            name: editingPool.name,
                            volumeGallons: editingPool.volumeGallons,
                            poolType: editingPool.poolType,
                            surfaceType: editingPool.surfaceType,
                            sanitizerType: editingPool.sanitizerType,
                            locationZip: editingPool.locationZip,
                            locationCity: editingPool.locationCity,
                            locationState: editingPool.locationState,
                            locationLat: editingPool.locationLat,
                            locationLon: editingPool.locationLon
                        )
                        let payload = UpdatePoolSyncPayload(serverPoolId: serverPoolId, request: updateRequest)
                        SyncManager.shared.queueMutation(
                            entityType: "pool",
                            entityId: editingPool.id,
                            operation: "update",
                            payload: payload,
                            modelContext: modelContext
                        )
                    } else {
                        let createRequest = CreatePoolRequest(
                            name: editingPool.name,
                            volumeGallons: editingPool.volumeGallons,
                            poolType: editingPool.poolType,
                            surfaceType: editingPool.surfaceType,
                            sanitizerType: editingPool.sanitizerType,
                            locationZip: editingPool.locationZip,
                            locationCity: editingPool.locationCity,
                            locationState: editingPool.locationState,
                            locationLat: editingPool.locationLat,
                            locationLon: editingPool.locationLon
                        )
                        let payload = CreatePoolSyncPayload(localPoolId: editingPool.id, request: createRequest)
                        SyncManager.shared.queueMutation(
                            entityType: "pool",
                            entityId: editingPool.id,
                            operation: "create",
                            payload: payload,
                            modelContext: modelContext
                        )
                    }
                }
            } else {
                let newPool = Pool(
                    userId: AuthManager.shared.currentUserId,
                    name: trimmedName,
                    volumeGallons: volumeGallons,
                    poolType: resolvedPoolType,
                    surfaceType: selectedKind == .spa ? .fiberglass : .plaster,
                    sanitizerType: selectedSanitizer,
                    locationZip: trimmedZip,
                    locationCity: trimmedCity,
                    locationState: trimmedState,
                    locationLat: geocoded?.latitude,
                    locationLon: geocoded?.longitude
                )
                modelContext.insert(newPool)
                appState.currentPool = newPool
                appState.hasCompletedOnboarding = true

                if hasLocationInput && geocoded == nil {
                    validationMessage = "Location couldn't be verified yet. Saved without live weather coordinates."
                }

                // Queue backend sync for Pro accounts; sync manager flushes immediately when online.
                if AuthManager.shared.isAuthenticated,
                   EntitlementManager.shared.hasAccess(to: .cloudSync) {
                    let request = CreatePoolRequest(
                        name: newPool.name,
                        volumeGallons: newPool.volumeGallons,
                        poolType: newPool.poolType,
                        surfaceType: newPool.surfaceType,
                        sanitizerType: newPool.sanitizerType,
                        locationZip: newPool.locationZip,
                        locationCity: newPool.locationCity,
                        locationState: newPool.locationState,
                        locationLat: newPool.locationLat,
                        locationLon: newPool.locationLon
                    )
                    let payload = CreatePoolSyncPayload(localPoolId: newPool.id, request: request)
                    SyncManager.shared.queueMutation(
                        entityType: "pool",
                        entityId: newPool.id,
                        operation: "create",
                        payload: payload,
                        modelContext: modelContext
                    )
                }
            }

            do {
                try modelContext.save()
                ObservabilityService.shared.track(
                    editingPool == nil ? AnalyticsEvent.poolCreated : AnalyticsEvent.poolUpdated,
                    properties: [
                        "pool_type": selectedKind == .pool ? resolvedPoolType : "spa",
                        "has_location": (hasLocationInput && geocoded != nil) ? "true" : "false"
                    ]
                )
                onSaved?()
                dismiss()
            } catch {
                ObservabilityService.shared.capture(
                    error: error,
                    context: ["scope": "water_body_save"]
                )
                validationMessage = "Could not save right now. Please try again."
            }

            isSaving = false
        }
    }

    private func deleteBody() {
        guard let editingPool else { return }
        let localPoolId = editingPool.id
        let serverPoolId = editingPool.serverId

        let userId = AuthManager.shared.currentUserId
        let descriptor = FetchDescriptor<Pool>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let remainingPool = ((try? modelContext.fetch(descriptor)) ?? [])
            .filter { $0.userId == userId }
            .first(where: { $0.id != editingPool.id })

        WeatherAutomationManager.shared.clearAutomation(for: editingPool.id)
        modelContext.delete(editingPool)

        do {
            try modelContext.save()

            if AuthManager.shared.isAuthenticated,
               EntitlementManager.shared.hasAccess(to: .cloudSync),
               let serverPoolId, !serverPoolId.isEmpty {
                let payload = DeletePoolSyncPayload(serverPoolId: serverPoolId)
                SyncManager.shared.queueMutation(
                    entityType: "pool",
                    entityId: localPoolId,
                    operation: "delete",
                    payload: payload,
                    modelContext: modelContext
                )
            }

            if appState.currentPool?.id == editingPool.id {
                appState.currentPool = remainingPool
            }
            if remainingPool == nil {
                appState.hasCompletedOnboarding = false
            }
            ObservabilityService.shared.track(
                AnalyticsEvent.poolDeleted,
                properties: ["pool_id": localPoolId.uuidString]
            )
            dismiss()
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "water_body_delete"]
            )
            validationMessage = "Could not delete right now. Please try again."
        }
    }
}

#Preview("My Pools • Variant A") {
    let appState = AppState()
    appState.themeVariant = .variantA
    ThemeVariant.current = .variantA

    return NavigationStack {
        MyPoolsView(appState: appState)
    }
    .environment(appState)
    .modelContainer(
        for: [
            Pool.self,
            Reading.self,
            MutationRecord.self,
            ChemicalLog.self,
            PoolNote.self,
            TreatmentMission.self,
            TreatmentMissionEvent.self
        ],
        inMemory: true
    )
}

#Preview("My Pools • Variant B") {
    let appState = AppState()
    appState.themeVariant = .variantB
    ThemeVariant.current = .variantB

    return NavigationStack {
        MyPoolsView(appState: appState)
    }
    .environment(appState)
    .modelContainer(
        for: [
            Pool.self,
            Reading.self,
            MutationRecord.self,
            ChemicalLog.self,
            PoolNote.self,
            TreatmentMission.self,
            TreatmentMissionEvent.self
        ],
        inMemory: true
    )
}
