import SwiftUI
import SwiftData
import UIKit

struct MainTabView: View {
    init() {
        // Keep the system tab bar hidden since we render a custom floating bar.
        UITabBar.appearance().isHidden = true
    }

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var keyboardHeight: CGFloat = 0
    @State private var showingQuickActions = false
    @State private var quickActionAlert: QuickActionAlert?
    @State private var quickActionModal: QuickActionModal?
    @State private var showingPaywall = false
    @State private var entitlementManager = EntitlementManager.shared
    @State private var homePath = NavigationPath()

    var body: some View {
        @Bindable var appState = appState
        let hideTabBarForKeyboard = appState.selectedTab == .test && keyboardHeight > 0

        ZStack(alignment: .bottom) {
            TabView(selection: $appState.selectedTab) {
                NavigationStack(path: $homePath) {
                    HomeView(appState: appState, homePath: $homePath)
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(for: HomeRoute.self) { route in
                            switch route {
                            case .readingDetail(let reading):
                                Text("Reading: \(reading.dateFormatted)")
                            case .chemicalDetail(let chemType):
                                if let pool = appState.currentPool {
                                    ChemicalDetailView(
                                        chemicalType: chemType,
                                        pool: pool,
                                        modelContext: modelContext
                                    )
                                }
                            }
                        }
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.home)

                NavigationStack {
                    if let pool = appState.currentPool {
                        TestChatView(vm: TestChatViewModel(pool: pool, modelContext: modelContext))
                    } else {
                        EmptyStateView(
                            icon: "bubble.left.and.bubble.right.fill",
                            title: "No Pool Yet",
                            message: "Set up your pool first to start testing."
                        )
                    }
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.test)

                NavigationStack {
                    if appState.currentPool != nil {
                        if entitlementManager.hasAccess(to: .advancedInsights) {
                            InsightsView(appState: appState)
                        } else {
                            InsightsLockedView {
                                showingPaywall = true
                            }
                        }
                    } else {
                        EmptyStateView(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "No Insights Yet",
                            message: "Set up your pool and run a test to unlock trend intelligence."
                        )
                    }
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.insights)

                NavigationStack {
                    MyPoolsView(appState: appState)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.myPools)
            }
            .toolbar(.hidden, for: .tabBar)
            .toolbarVisibility(.hidden, for: .tabBar)

            if !hideTabBarForKeyboard {
                ModernTabBar(
                    selectedTab: $appState.selectedTab,
                    colorScheme: colorScheme,
                    reduceMotion: reduceMotion,
                    onQuickAction: {
                        showingQuickActions = true
                        HapticManager.impact(.light)
                    }
                )
                    .padding(.horizontal, 0)
                    .padding(.bottom, 0)
                    .transition(
                        reduceMotion
                            ? .identity
                            : .move(edge: .bottom).combined(with: .opacity)
                    )
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: hideTabBarForKeyboard)
        .sheet(isPresented: $showingQuickActions) {
            QuickActionsSheet { action in
                handleQuickAction(action, appState: appState)
            }
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView(context: .insights)
        }
        .sheet(item: $quickActionModal) { modal in
            switch modal {
            case .logChemical:
                QuickLogChemicalSheet(pool: appState.currentPool) {
                    quickActionAlert = QuickActionAlert(
                        title: "Chemical Logged",
                        message: "Your chemical addition was saved."
                    )
                }
                .presentationDetents([.medium, .large])
            case .addNote:
                QuickAddNoteSheet(pool: appState.currentPool) {
                    quickActionAlert = QuickActionAlert(
                        title: "Note Saved",
                        message: "Your note was attached to this water body."
                    )
                }
                .presentationDetents([.height(360)])
            }
        }
        .alert(item: $quickActionAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            keyboardHeight = keyboardHeight(from: notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
        .onChange(of: appState.selectedTab) {
            HapticManager.selection()
        }
        .task {
            if appState.currentPool == nil {
                let userId = AuthManager.shared.currentUserId
                let descriptor = FetchDescriptor<Pool>(
                    sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
                )
                let allPools = (try? modelContext.fetch(descriptor)) ?? []
                if let pool = allPools.first(where: { $0.userId == userId }) {
                    appState.currentPool = pool
                }
            }
        }
    }

    private func handleQuickAction(_ action: QuickActionType, appState: AppState) {
        switch action {
        case .testWater:
            if reduceMotion {
                appState.selectedTab = .test
            } else {
                withAnimation(Theme.Animations.snappy) {
                    appState.selectedTab = .test
                }
            }
            HapticManager.impact(.medium)
        case .logChemical:
            guard appState.currentPool != nil else {
                quickActionAlert = QuickActionAlert(
                    title: "No Active Water Body",
                    message: "Add or select a pool first in My Pools."
                )
                HapticManager.notification(.warning)
                return
            }
            quickActionModal = .logChemical
            HapticManager.impact(.medium)
        case .addNote:
            guard appState.currentPool != nil else {
                quickActionAlert = QuickActionAlert(
                    title: "No Active Water Body",
                    message: "Add or select a pool first in My Pools."
                )
                HapticManager.notification(.warning)
                return
            }
            quickActionModal = .addNote
            HapticManager.impact(.medium)
        }
    }

    private func keyboardHeight(from notification: Notification) -> CGFloat {
        guard
            let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
        else {
            return 0
        }
        let screenMaxY = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?
            .screen
            .bounds
            .maxY ?? keyboardFrame.maxY
        let overlap = screenMaxY - keyboardFrame.minY
        return max(0, overlap)
    }
}

private struct InsightsLockedView: View {
    let onUpgrade: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Insights")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Text("Advanced trend intelligence is available in PoolBright Pro.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Theme.Spacing.md)

                PremiumFeatureLockCard(
                    title: "Unlock Pro Insights",
                    subtitle: "See stability scoring, weather-aware recommendations, and mission snapshots across time windows.",
                    buttonTitle: "View Plans",
                    icon: "chart.line.uptrend.xyaxis.circle.fill",
                    action: onUpgrade
                )

                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Included with Pro")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    lockedBenefitRow(icon: "clock.arrow.trianglehead.counterclockwise.rotate.90", text: "Historical chemistry trend windows")
                    lockedBenefitRow(icon: "cloud.sun.rain.fill", text: "Weather impact intelligence with strategy prompts")
                    lockedBenefitRow(icon: "scope", text: "Mission progress snapshots and confidence tracking")
                }
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, 124)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
    }

    private func lockedBenefitRow(icon: String, text: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(Theme.Colors.poolTeal)
                .font(.caption)
            Text(text)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Spacer()
        }
    }
}

// MARK: - Floating Tab Bar

private struct ModernTabBar: View {
    @Binding var selectedTab: Tab
    let colorScheme: ColorScheme
    let reduceMotion: Bool
    let onQuickAction: () -> Void
    @Namespace private var tabIndicator
    private let dockedTopRadius: CGFloat = 10

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            tabButton(.home)
            tabButton(.test)
            quickActionButton
            tabButton(.insights)
            tabButton(.myPools)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.top, Theme.Spacing.xs)
        .padding(.bottom, Theme.Spacing.sm)
        .background {
            UnevenRoundedRectangle(
                cornerRadii: .init(
                    topLeading: dockedTopRadius,
                    bottomLeading: 0,
                    bottomTrailing: 0,
                    topTrailing: dockedTopRadius
                ),
                style: .continuous
            )
                .fill(Theme.Colors.tabBarSurface(colorScheme))
                .overlay {
                    UnevenRoundedRectangle(
                        cornerRadii: .init(
                            topLeading: dockedTopRadius,
                            bottomLeading: 0,
                            bottomTrailing: 0,
                            topTrailing: dockedTopRadius
                        ),
                        style: .continuous
                    )
                        .stroke(Theme.Colors.tabBarStroke(colorScheme), lineWidth: 0.8)
                }
                .shadow(color: Theme.Colors.tabBarShadow(colorScheme), radius: 8, x: 0, y: -2)
        }
    }

    private var quickActionButton: some View {
        Button {
            onQuickAction()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.onPrimaryButton)
                .frame(width: 48, height: 48)
                .background(Theme.Colors.ctaGradient, in: Circle())
                .overlay {
                    Circle()
                        .stroke(Theme.Colors.tabBarStroke(colorScheme), lineWidth: 0.8)
                }
                .shadow(color: Theme.Colors.midnight.opacity(0.2), radius: 8, x: 0, y: 3)
                .offset(y: -2)
                .scaleEffect(selectedTab == .test ? 1.03 : 1.0)
                .animation(
                    reduceMotion ? nil : Theme.Animations.snappy,
                    value: selectedTab == .test
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab_quickAction")
        .accessibilityLabel("Quick Test")
        .accessibilityHint("Opens quick actions for testing, chemical logs, and notes.")
    }

    @ViewBuilder
    private func tabButton(_ tab: Tab) -> some View {
        let isActive = selectedTab == tab

        Button {
            withAnimation(Theme.Animations.snappy) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: Theme.Spacing.xxxs) {
                Image(systemName: isActive ? tab.selectedIconName : tab.iconName)
                    .font(.system(size: 17, weight: isActive ? .semibold : .regular))
                    .symbolRenderingMode(.hierarchical)
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(
                        isActive
                            ? Theme.Colors.adaptiveTextPrimary(colorScheme)
                            : Theme.Colors.adaptiveTextSecondary(colorScheme)
                    )
                    .frame(height: 20)

                Text(tab.title)
                    .font(.system(.caption2, design: .rounded, weight: isActive ? .semibold : .medium))
                    .lineLimit(1)
                    .foregroundStyle(
                        isActive
                            ? Theme.Colors.adaptiveTextPrimary(colorScheme)
                            : Theme.Colors.adaptiveTextSecondary(colorScheme)
                    )
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.xs)
            .background {
                if isActive {
                    RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                        .fill(Theme.Colors.activeTabGradient)
                        .matchedGeometryEffect(id: "active-tab", in: tabIndicator)
                        .overlay {
                            RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                                .stroke(Theme.Colors.activeTabStroke(colorScheme), lineWidth: 0.8)
                        }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab_\(tab.rawValue)")
        .accessibilityLabel(tab.title)
        .accessibilityHint("Switches to the \(tab.title) tab.")
        .accessibilityValue(isActive ? "Selected" : "Not selected")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

private enum QuickActionType: String, CaseIterable, Identifiable {
    case testWater
    case logChemical
    case addNote

    var id: String { rawValue }

    var title: String {
        switch self {
        case .testWater: "Test Water"
        case .logChemical: "Log Chemical"
        case .addNote: "Add Note"
        }
    }

    var subtitle: String {
        switch self {
        case .testWater: "Start guided chemistry test"
        case .logChemical: "Track chemicals you just added"
        case .addNote: "Save an observation for later"
        }
    }

    var icon: String {
        switch self {
        case .testWater: "testtube.2"
        case .logChemical: "drop.fill"
        case .addNote: "note.text.badge.plus"
        }
    }
}

private struct QuickActionAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private enum QuickActionModal: String, Identifiable {
    case logChemical
    case addNote

    var id: String { rawValue }
}

private enum QuickLogChemicalType: String, CaseIterable, Identifiable {
    case liquidChlorine = "Liquid Chlorine"
    case muriaticAcid = "Muriatic Acid"
    case bakingSoda = "Baking Soda"
    case sodaAsh = "Soda Ash"
    case stabilizer = "Stabilizer (CYA)"
    case calciumHardness = "Calcium Hardness"
    case algaecide = "Algaecide"

    var id: String { rawValue }
}

private struct QuickLogChemicalSheet: View {
    let pool: Pool?
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedChemical: QuickLogChemicalType = .liquidChlorine
    @State private var amountText = ""
    @State private var unit: ChemicalDoseUnit = .flOz
    @State private var note = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if let pool {
                    Section("Water Body") {
                        Text(pool.name)
                    }
                } else {
                    Section {
                        Text("No active water body selected.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Chemical") {
                    Picker("Chemical", selection: $selectedChemical) {
                        ForEach(QuickLogChemicalType.allCases) { chemical in
                            Text(chemical.rawValue).tag(chemical)
                        }
                    }

                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)

                    Picker("Unit", selection: $unit) {
                        ForEach(ChemicalDoseUnit.allCases) { doseUnit in
                            Text(doseUnit.label).tag(doseUnit)
                        }
                    }
                }

                Section("Note (optional)") {
                    TextField("Added after test; circulated for 30 min", text: $note, axis: .vertical)
                        .lineLimit(3...5)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(Theme.Colors.error)
                    }
                }
            }
            .tint(Theme.Colors.poolTeal)
            .scrollContentBackground(colorScheme == .dark ? .automatic : .hidden)
            .navigationTitle("Log Chemical")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving..." : "Save") {
                        save()
                    }
                    .disabled(isSaving || pool == nil)
                }
            }
        }
    }

    private func save() {
        guard !isSaving else { return }
        guard let pool else { return }

        let normalized = amountText.replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amount = Double(normalized), amount > 0 else {
            errorMessage = "Enter a valid amount greater than 0."
            return
        }

        isSaving = true
        errorMessage = nil

        let entry = ChemicalLog(
            pool: pool,
            chemicalName: selectedChemical.rawValue,
            amount: amount,
            unit: unit,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        modelContext.insert(entry)

        do {
            try modelContext.save()
            HapticManager.notification(.success)
            onSaved()
            dismiss()
        } catch {
            errorMessage = "Could not save this chemical log."
            isSaving = false
        }
    }
}

private struct QuickAddNoteSheet: View {
    let pool: Pool?
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var noteText = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                if let pool {
                    Text(pool.name)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No active water body selected.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(.secondary)
                }

                TextField("Type a note...", text: $noteText, axis: .vertical)
                    .lineLimit(6...10)
                    .padding(Theme.Spacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                            .fill(Color(uiColor: .secondarySystemBackground))
                    )

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Theme.Colors.error)
                }

                Spacer(minLength: 0)
            }
            .padding(Theme.Spacing.lg)
            .navigationTitle("Add Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving..." : "Save") {
                        save()
                    }
                    .disabled(isSaving || pool == nil)
                }
            }
        }
    }

    private func save() {
        guard !isSaving else { return }
        guard let pool else { return }

        let trimmed = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Add a short note before saving."
            return
        }

        isSaving = true
        errorMessage = nil

        modelContext.insert(PoolNote(pool: pool, content: trimmed))

        do {
            try modelContext.save()
            HapticManager.notification(.success)
            onSaved()
            dismiss()
        } catch {
            errorMessage = "Could not save this note."
            isSaving = false
        }
    }
}

private struct QuickActionsSheet: View {
    let onSelect: (QuickActionType) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            Capsule()
                .fill(Theme.Colors.adaptiveTextSecondary(colorScheme).opacity(0.26))
                .frame(width: 46, height: 5)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, Theme.Spacing.xs)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Quick Actions")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                Text("Choose a fast path from anywhere in the app.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(QuickActionType.allCases) { action in
                    Button {
                        onSelect(action)
                        dismiss()
                    } label: {
                        HStack(spacing: Theme.Spacing.sm) {
                            Image(systemName: action.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Theme.Colors.poolTeal)
                                .frame(width: 36, height: 36)
                                .background(Theme.Colors.poolTeal.opacity(0.14), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))

                            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                Text(action.title)
                                    .font(Theme.Typography.headline)
                                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                                Text(action.subtitle)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                            }

                            Spacer()
                        }
                        .padding(Theme.Spacing.sm)
                        .background(
                            Theme.Colors.adaptiveCard(colorScheme),
                            in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.lg)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
    }
}

#Preview("Tab Bar • Variant A") {
    let appState = AppState()
    appState.themeVariant = .variantA
    ThemeVariant.current = .variantA

    return MainTabView()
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

#Preview("Tab Bar • Variant B") {
    let appState = AppState()
    appState.themeVariant = .variantB
    ThemeVariant.current = .variantB

    return MainTabView()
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
