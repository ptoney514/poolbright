import SwiftUI
import SwiftData

struct HomeView: View {
    @Bindable var appState: AppState
    @Binding var homePath: NavigationPath
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = HomeViewModel()
    @State private var weatherService = WeatherService()
    @State private var weatherAlerts: [WeatherAlert] = []
    @State private var appeared = false
    @State private var animateHeaderOrb = false
    @State private var showingAccountSheet = false
    @State private var showingPaywall = false
    @State private var entitlementManager = EntitlementManager.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let tabBarClearance: CGFloat = 86

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    gradientHeader

                    VStack(spacing: Theme.Spacing.lg) {
                        if AuthManager.shared.isGuestMode {
                            guestAccessCard
                                .staggeredAppear(index: 0, appeared: appeared)
                        }

                        // V7 Weather Strip
                        WeatherStripView(weather: viewModel.weatherSnapshot)
                            .staggeredAppear(index: 1, appeared: appeared)

                        // V7 Readiness Gauge
                        ReadinessGaugeView(
                            score: viewModel.readinessScore,
                            lastScore: viewModel.lastScore,
                            streakResult: viewModel.streakResult,
                            testedCount: viewModel.activeSession.enteredCount
                        )
                        .staggeredAppear(index: 2, appeared: appeared)

                        // V7 Chemical Input Grid
                        ChemicalGridView(
                            fcText: $viewModel.activeSession.fcText,
                            ccText: $viewModel.activeSession.ccText,
                            phText: $viewModel.activeSession.phText,
                            alkText: $viewModel.activeSession.alkText,
                            cyaText: $viewModel.activeSession.cyaText,
                            evaluations: viewModel.evaluationLevels,
                            onCardTap: { chemType in
                                homePath.append(HomeRoute.chemicalDetail(chemType))
                            }
                        )
                        .staggeredAppear(index: 3, appeared: appeared)
                        .onChange(of: viewModel.activeSession.fcText) { _, _ in viewModel.onInputChanged() }
                        .onChange(of: viewModel.activeSession.ccText) { _, _ in viewModel.onInputChanged() }
                        .onChange(of: viewModel.activeSession.phText) { _, _ in viewModel.onInputChanged() }
                        .onChange(of: viewModel.activeSession.alkText) { _, _ in viewModel.onInputChanged() }
                        .onChange(of: viewModel.activeSession.cyaText) { _, _ in viewModel.onInputChanged() }

                        // V7 Intelligence Panel
                        IntelPanelView(evaluations: viewModel.evaluations)
                            .staggeredAppear(index: 4, appeared: appeared)

                        // V7 Suggestion Card
                        if let suggestion = viewModel.suggestion {
                            SuggestionCardView(suggestion: suggestion) {
                                viewModel.suggestion = nil
                            }
                            .staggeredAppear(index: 5, appeared: appeared)
                        }

                        // Existing sections as fallback
                        if viewModel.hasReadings {
                            actionsSection
                                .staggeredAppear(index: 6, appeared: appeared)

                            if !recentActivity.isEmpty {
                                recentActivitySection
                                    .staggeredAppear(index: 7, appeared: appeared)
                            }
                        } else if viewModel.activeSession.enteredCount == 0 {
                            emptyStateSection
                                .staggeredAppear(index: 6, appeared: appeared)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .offset(y: -50)
                }
                .padding(.bottom, tabBarClearance + Theme.Spacing.lg)
            }
            .scrollIndicators(.hidden)
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        }
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: $showingAccountSheet) {
            SignInView(allowsGuestContinue: false)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView(context: .homeAI)
        }
        .onChange(of: appState.currentPool) { _, newPool in
            viewModel.pool = newPool
            refreshWeather(for: newPool)
        }
        .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                showingAccountSheet = false
            }
        }
        .onAppear {
            viewModel.pool = appState.currentPool
            viewModel.computeStreak()
            refreshWeather(for: appState.currentPool)

            if reduceMotion {
                appeared = true
                animateHeaderOrb = false
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }

                withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) {
                    animateHeaderOrb = true
                }
            }
        }
    }

    // MARK: - Gradient Header

    private var gradientHeader: some View {
        ZStack(alignment: .bottomLeading) {
            CurvedBottomShape(curveDepth: 42)
                .fill(Theme.Colors.headerGradient)
                .frame(height: 298)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Theme.Colors.accent.opacity(0.6), .clear],
                                center: .center,
                                startRadius: 4,
                                endRadius: 170
                            )
                        )
                        .frame(width: 220, height: 220)
                        .offset(x: 70, y: -10)
                        .scaleEffect(animateHeaderOrb ? 1.12 : 0.92)
                        .blur(radius: 4)
                }

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("PoolBright")
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.72))

                Text(viewModel.poolName)
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(.white)

                HStack(spacing: Theme.Spacing.md) {
                    Label(viewModel.sanitizerLabel, systemImage: "drop.fill")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(.white.opacity(0.82))

                    Label(viewModel.lastTestedText, systemImage: "clock")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(.white.opacity(0.82))
                }

                Text("Weather-aware chemistry guidance is now built in")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(.top, Theme.Spacing.xxxs)
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, 72)
        }
    }

    // MARK: - Pool Status Card

    private var poolStatusCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(viewModel.statusCardTitle)
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    Text(viewModel.statusSummary)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                }

                Spacer()

                statusBadge
            }

            if let staleReference = viewModel.staleReferenceText {
                HStack(spacing: Theme.Spacing.xxs) {
                    Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                        .font(.caption)
                    Text(staleReference)
                        .font(Theme.Typography.caption)
                }
                .foregroundStyle(Theme.Colors.warning)
            }

            if !viewModel.whatIsGood.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    ForEach(viewModel.whatIsGood, id: \.self) { item in
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.Colors.success)
                                .font(.caption)
                            Text(item)
                                .font(Theme.Typography.footnote)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        }
                    }
                }
            }
        }
        .padding(Theme.Spacing.lg)
        .glassCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Pool status")
        .accessibilityValue(viewModel.statusSummary)
    }

    private var guestAccessCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Label("Guest Mode", systemImage: "person.crop.circle.badge.questionmark")
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Spacer()

                Text("Limited")
                    .font(Theme.Typography.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(.white.opacity(0.22), in: Capsule())
            }

            Text("Sign in or create an account to sync pools, protect data across devices, and unlock premium AI features.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(.white.opacity(0.92))

            Button {
                showingAccountSheet = true
                HapticManager.impact(.light)
            } label: {
                Text("Sign In / Sign Up")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.poolTeal)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens sign in and account creation.")
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.guestCardGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.22), radius: 12, x: 0, y: 6)
    }

    @ViewBuilder
    private var statusBadge: some View {
        if viewModel.isLatestReadingStale {
            HStack(spacing: Theme.Spacing.xxs) {
                Image(systemName: "clock.badge.exclamationmark")
                    .font(Theme.Typography.caption)
                Text("Stale")
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, Theme.Spacing.xs)
            .padding(.vertical, Theme.Spacing.xxs)
            .background(Theme.Colors.warning.opacity(0.16))
            .foregroundStyle(Theme.Colors.warning)
            .clipShape(Capsule())
        } else {
            StatusBadgeView(status: viewModel.poolStatus)
        }
    }

    // MARK: - WeatherKit-Driven Card

    private var weatherReadinessCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Label("Weather Intelligence", systemImage: "cloud.sun.rain.fill")
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Spacer()

                Text(displayWeather?.1 == true ? "LIVE" : "UNAVAILABLE")
                    .font(Theme.Typography.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(.white.opacity(0.24), in: Capsule())
                    .foregroundStyle(.white)
            }

            if let weather = displayWeather?.0 {
                HStack(alignment: .center, spacing: Theme.Spacing.md) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                        Text("\(Int(weather.tempF.rounded()))°")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)

                        Text("\(weather.condition.displayName) • Humidity \(Int(weather.humidity.rounded()))%")
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(.white.opacity(0.85))
                    }

                    Spacer()

                    Image(systemName: weatherSymbol(for: weather.condition))
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.white)
                        .symbolEffect(
                            .pulse,
                            options: .repeating,
                            isActive: !reduceMotion
                        )
                }

                Text(doseAdjustmentCopy(for: weather))
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(.white)

                if !activeWeatherAlerts.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Spacing.xs) {
                            ForEach(activeWeatherAlerts.prefix(3), id: \.title) { alert in
                                HStack(spacing: Theme.Spacing.xxs) {
                                    Image(systemName: alert.icon)
                                    Text(alert.title)
                                }
                                .font(Theme.Typography.caption)
                                .foregroundStyle(.white)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(.white.opacity(0.2), in: Capsule())
                            }
                        }
                    }
                }
            } else {
                Text(weatherUnavailableMessage)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(.white.opacity(0.9))

                if let weatherDiagnosticDetails {
                    Text(weatherDiagnosticDetails)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.weatherCardGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.28), radius: 16, x: 0, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Weather intelligence")
        .accessibilityValue(weatherAccessibilityValue)
    }

    private var displayWeather: (WeatherConditions, Bool)? {
        guard let pool = viewModel.pool else { return nil }

        if let latitude = pool.locationLat,
           let longitude = pool.locationLon,
           let conditions = weatherService.liveConditions(for: latitude, longitude: longitude) {
            return (conditions, true)
        }

        return nil
    }

    private var activeWeatherAlerts: [WeatherAlert] {
        weatherAlerts
    }

    private var weatherUnavailableMessage: String {
        let hasPool = viewModel.pool != nil
        let hasCoordinates = (viewModel.pool?.locationLat != nil && viewModel.pool?.locationLon != nil)
        return WeatherAvailabilityCopy.unavailableMessage(
            context: .home,
            hasPool: hasPool,
            hasCoordinates: hasCoordinates,
            lastError: weatherService.lastError
        )
    }

    private var weatherDiagnosticDetails: String? {
        weatherService.diagnosticDetailsForDisplay
    }

    private func refreshWeather(for pool: Pool?) {
        weatherAlerts.removeAll()

        guard let pool else {
            weatherService.clearCachedConditions()
            return
        }

        let zip = pool.locationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = pool.locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = pool.locationState.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let latitude = pool.locationLat, let longitude = pool.locationLon else {
            weatherService.clearCachedConditions()

            let hasLocationInput = !zip.isEmpty || !city.isEmpty || !state.isEmpty
            guard hasLocationInput else {
                weatherAlerts = []
                return
            }

            let poolID = pool.id
            Task { @MainActor in
                guard appState.currentPool?.id == poolID else { return }

                if let geocoded = await GeocodingService.shared.geocode(zip: zip, city: city, state: state) {
                    pool.locationLat = geocoded.latitude
                    pool.locationLon = geocoded.longitude
                    pool.updatedAt = Date()
                    try? modelContext.save()

                    await weatherService.fetchWeather(latitude: geocoded.latitude, longitude: geocoded.longitude)
                    guard appState.currentPool?.id == poolID else { return }

                    if let current = weatherService.liveConditions(for: geocoded.latitude, longitude: geocoded.longitude) {
                        weatherAlerts = WeatherAdvisor.evaluate(current)
                        viewModel.weatherSnapshot = current.toWeatherSnapshot()
                    } else {
                        weatherAlerts = []
                    }
                } else {
                    weatherAlerts = []
                }
            }
            return
        }

        let poolID = pool.id
        Task { @MainActor in
            await weatherService.fetchWeather(latitude: latitude, longitude: longitude)
            guard appState.currentPool?.id == poolID else { return }

            if let current = weatherService.liveConditions(for: latitude, longitude: longitude) {
                weatherAlerts = WeatherAdvisor.evaluate(current)
                viewModel.weatherSnapshot = current.toWeatherSnapshot()
            } else {
                weatherAlerts = []
            }
        }
    }

    private func doseAdjustmentCopy(for conditions: WeatherConditions) -> String {
        if conditions.condition.isRainy {
            return "Rain risk detected: add roughly 10% chlorine buffer and retest after precipitation."
        }

        if conditions.uvIndex > 8 {
            return "High UV day: chlorine burn-off will rise. Plan a quick FC check at sunset."
        }

        if conditions.tempF > 90 {
            return "Warm water today increases demand. Keep circulation high through late afternoon."
        }

        return "Weather looks stable. Keep your normal dosing cadence and verify in 48 hours."
    }

    private func weatherSymbol(for condition: WeatherConditionType) -> String {
        switch condition {
        case .clear: "sun.max.fill"
        case .cloudy: "cloud.fill"
        case .rain, .drizzle, .heavyRain: "cloud.rain.fill"
        case .snow: "cloud.snow.fill"
        case .thunderstorm: "cloud.bolt.rain.fill"
        case .foggy: "cloud.fog.fill"
        case .windy: "wind"
        case .other: "cloud.sun.fill"
        }
    }

    // MARK: - Chemistry Cards

    private var chemistryMiniCards: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Latest Readings")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.xs), count: 4), spacing: Theme.Spacing.xs) {
                ChemMiniCard(
                    label: "FC",
                    value: viewModel.fcValue,
                    status: chemStatus(for: viewModel.latestReading?.fc, metric: .fc),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "pH",
                    value: viewModel.phValue,
                    status: chemStatus(for: viewModel.latestReading?.ph, metric: .ph),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "TA",
                    value: viewModel.taValue,
                    status: chemStatus(for: viewModel.latestReading?.ta, metric: .ta),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "CYA",
                    value: viewModel.cyaValue,
                    status: chemStatus(for: viewModel.latestReading?.cya, metric: .cya),
                    colorScheme: colorScheme
                )
            }
        }
    }

    private func chemStatus(for value: Double?, metric: ChartMetric) -> ChemStatus {
        guard let value, let range = metric.idealRange else { return .unknown }
        if range.contains(value) { return .good }
        let lower = range.lowerBound
        let upper = range.upperBound
        let margin = (upper - lower) * 0.5
        if value >= lower - margin && value <= upper + margin { return .warning }
        return .critical
    }

    // MARK: - AI Insight Card

    @ViewBuilder
    private var aiInsightCard: some View {
        if entitlementManager.hasAccess(to: .aiRecommendations) {
            Button {
                HapticManager.impact(.light)
                if reduceMotion {
                    appState.selectedTab = .insights
                } else {
                    withAnimation(Theme.Animations.snappy) {
                        appState.selectedTab = .insights
                    }
                }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background((ThemeVariant.current == .variantB ? Theme.Colors.card.opacity(0.3) : .white.opacity(0.2)))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text("AI Insight")
                            .font(Theme.Typography.footnote)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white.opacity(0.8))

                        Text(viewModel.statusSummary)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(.white)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.aiGradient)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
                .themed(shadow: Theme.Shadows.md)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("AI Insight")
            .accessibilityHint("Opens the insights tab with trend intelligence.")
        } else {
            PremiumFeatureLockCard(
                title: "AI Insight is Pro",
                subtitle: "Unlock personalized AI recommendations and advanced analysis tied to your latest readings.",
                buttonTitle: "Upgrade to Pro",
                icon: "sparkles.rectangle.stack.fill"
            ) {
                showingPaywall = true
            }
        }
    }

    // MARK: - Actions Section

    @ViewBuilder
    private var actionsSection: some View {
        if !viewModel.pendingActions.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Recommended Actions")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                ForEach(viewModel.pendingActions) { action in
                    actionRow(action)
                }
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
    }

    private func actionRow(_ action: DosageAction) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: action.chemical.icon)
                .font(.system(size: 20))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(action.chemical.label)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Text(action.amountFriendly)
                    .font(Theme.Typography.monoSmall)
                    .foregroundStyle(Theme.Colors.accent)

                Text(action.reason)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            Spacer()

            Text(action.urgency.label)
                .font(Theme.Typography.caption)
                .foregroundStyle(urgencyColor(action.urgency))
                .padding(.horizontal, Theme.Spacing.xs)
                .padding(.vertical, Theme.Spacing.xxs)
                .background(urgencyColor(action.urgency).opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(action.chemical.label)
        .accessibilityValue("\(action.amountFriendly). \(action.reason)")
    }

    private func urgencyColor(_ urgency: DosageAction.Urgency) -> Color {
        switch urgency {
        case .now: Theme.Colors.error
        case .soon: Theme.Colors.warning
        case .routine: Theme.Colors.poolTeal
        case .monitor: Theme.Colors.adaptiveTextSecondary(colorScheme)
        }
    }

    // MARK: - Recent Activity

    private var recentActivity: [PoolActivityItem] {
        guard let pool = viewModel.pool else { return [] }

        let chemicalItems = pool.chemicalLogs
            .map { log in
                PoolActivityItem(
                    title: "Added \(log.chemicalName)",
                    subtitle: "\(log.amountFormatted) • \(log.createdAt.timeAgoShort)",
                    icon: "drop.fill",
                    date: log.createdAt
                )
            }

        let noteItems = pool.notes
            .map { note in
                PoolActivityItem(
                    title: "Note",
                    subtitle: "\(note.content) • \(note.createdAt.timeAgoShort)",
                    icon: "note.text",
                    date: note.createdAt
                )
            }

        return (chemicalItems + noteItems)
            .sorted { $0.date > $1.date }
            .prefix(3)
            .map { $0 }
    }

    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Recent Activity")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            ForEach(recentActivity) { item in
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    Image(systemName: item.icon)
                        .foregroundStyle(Theme.Colors.poolTeal)
                        .frame(width: 20, height: 20)

                    VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                        Text(item.title)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                        Text(item.subtitle)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                            .lineLimit(2)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.vertical, Theme.Spacing.xs)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Empty State

    private var emptyStateSection: some View {
        EmptyStateView(
            title: "No Tests Yet",
            subtitle: "Test your pool water to get personalized chemical dosage recommendations.",
            systemImage: "testtube.2",
            actionTitle: "Test My Water"
        ) {
            appState.selectedTab = .test
        }
        .padding(.top, Theme.Spacing.lg)
    }
}

private struct PoolActivityItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let date: Date
}

// MARK: - Chemistry Mini Card

enum ChemStatus {
    case good, warning, critical, unknown

    var color: Color {
        switch self {
        case .good: Theme.Colors.success
        case .warning: Theme.Colors.warning
        case .critical: Theme.Colors.error
        case .unknown: Theme.Colors.textSecondary
        }
    }
}

private struct ChemMiniCard: View {
    let label: String
    let value: String
    let status: ChemStatus
    let colorScheme: ColorScheme

    var body: some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Text(value)
                .font(Theme.Typography.monoMedium)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            RoundedRectangle(cornerRadius: Theme.Radii.xs)
                .fill(status.color)
                .frame(height: 3)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.xs)
        .background(Theme.Colors.adaptiveCard(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
        .shadow(color: Theme.Colors.tealShadow, radius: 4, y: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value), \(status.accessibilityLabel)")
    }
}

private extension HomeView {
    var weatherAccessibilityValue: String {
        guard let weather = displayWeather?.0 else {
            return weatherUnavailableMessage
        }
        return "\(Int(weather.tempF.rounded())) degrees. \(weather.condition.displayName). Humidity \(Int(weather.humidity.rounded())) percent."
    }
}

private extension ChemStatus {
    var accessibilityLabel: String {
        switch self {
        case .good:
            "in range"
        case .warning:
            "watch"
        case .critical:
            "needs action"
        case .unknown:
            "unknown"
        }
    }
}

#Preview("Home • Variant A") {
    let appState = AppState()
    appState.themeVariant = .variantA
    ThemeVariant.current = .variantA

    return HomeView(appState: appState, homePath: .constant(NavigationPath()))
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

#Preview("Home • Variant B") {
    let appState = AppState()
    appState.themeVariant = .variantB
    ThemeVariant.current = .variantB

    return HomeView(appState: appState, homePath: .constant(NavigationPath()))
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
