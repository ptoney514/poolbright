import SwiftUI
import Charts
import SwiftData

struct InsightsView: View {
    @Bindable var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedWindow: InsightsWindow = .thirtyDays
    @State private var selectedMetric: ChartMetric = .fc
    @State private var weatherService = WeatherService()
    @State private var weatherAlerts: [WeatherAlert] = []
    @State private var activeMission: TreatmentMission?
    @State private var recentMissionEvents: [TreatmentMissionEvent] = []
    @State private var appeared = false

    private var pool: Pool? { appState.currentPool }

    private var allReadings: [Reading] {
        (pool?.readings ?? []).sorted { $0.createdAt > $1.createdAt }
    }

    private var filteredReadings: [Reading] {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -selectedWindow.days, to: Date()) else {
            return allReadings
        }
        return allReadings.filter { $0.createdAt >= cutoff }
    }

    private var metricPoints: [InsightPoint] {
        filteredReadings
            .sorted { $0.createdAt < $1.createdAt }
            .compactMap { reading in
                guard let value = selectedMetric.extractor(reading) else { return nil }
                return InsightPoint(date: reading.createdAt, value: value)
            }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header
                    .staggeredAppear(index: 0, appeared: appeared)

                stabilityHeroCard
                    .staggeredAppear(index: 1, appeared: appeared)

                if let mission = activeMission {
                    missionFocusCard(mission)
                        .staggeredAppear(index: 2, appeared: appeared)
                }

                metricTrendCard
                    .staggeredAppear(index: 3, appeared: appeared)

                weatherImpactCard
                    .staggeredAppear(index: 4, appeared: appeared)

                recommendationsCard
                    .staggeredAppear(index: 5, appeared: appeared)

                if let pool {
                    NavigationLink {
                        HistoryView(vm: HistoryViewModel(pool: pool))
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundStyle(Theme.Colors.poolTeal)
                            Text("View Full History")
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        }
                        .padding(Theme.Spacing.md)
                        .adaptiveCardStyle(colorScheme)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("view_full_history_link")
                    .staggeredAppear(index: 6, appeared: appeared)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 124)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
            refreshWeather(for: appState.currentPool)
            refreshMissionSnapshot()
        }
        .onChange(of: appState.currentPool?.id) { _, _ in
            refreshWeather(for: appState.currentPool)
            refreshMissionSnapshot()
        }
        .onChange(of: selectedWindow) { _, _ in
            if !reduceMotion {
                withAnimation(Theme.Animations.snappy) {}
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Insights")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Trend intelligence for \(pool?.name ?? "your water")")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            HStack(spacing: Theme.Spacing.xs) {
                ForEach(InsightsWindow.allCases) { window in
                    Button {
                        if reduceMotion {
                            selectedWindow = window
                        } else {
                            withAnimation(Theme.Animations.snappy) {
                                selectedWindow = window
                            }
                        }
                    } label: {
                        WindowChip(title: window.label, isSelected: selectedWindow == window)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(window.days)-day window")
                    .accessibilityValue(selectedWindow == window ? "Selected" : "Not selected")
                }
            }
        }
        .padding(.top, Theme.Spacing.sm)
    }

    // MARK: - Stability Card

    private var stabilityHeroCard: some View {
        HStack(spacing: Theme.Spacing.lg) {
            stabilityRing

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Water Stability")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)

                Text(consistencyLabel)
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(.white.opacity(0.82))

                if let delta = metricDelta {
                    InsightPill(
                        text: deltaDescription(delta),
                        tint: delta >= 0 ? Theme.Colors.success : Theme.Colors.warning
                    )
                } else {
                    InsightPill(text: "Need at least 2 tests for delta", tint: .white)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.headerGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous)
                .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.35), radius: 18, x: 0, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Water stability")
        .accessibilityValue("\(stabilityScore) out of 100. \(consistencyLabel)")
    }

    private var stabilityRing: some View {
        let progress = max(0.0, min(1.0, Double(stabilityScore) / 100.0))

        return ZStack {
            Circle()
                .stroke(.white.opacity(0.18), lineWidth: 10)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Theme.Colors.accentGradient,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : Theme.Animations.smooth, value: progress)

            VStack(spacing: 0) {
                Text("\(stabilityScore)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("score")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(width: 106, height: 106)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stability score")
        .accessibilityValue("\(stabilityScore) out of 100")
    }

    // MARK: - Mission Focus

    private func missionFocusCard(_ mission: TreatmentMission) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Label("Active Mission", systemImage: "scope")
                    .font(Theme.Typography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.82))

                Spacer()

                Text(mission.phase.label)
                    .font(Theme.Typography.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(.white.opacity(0.2), in: Capsule())
            }

            Text(mission.title)
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)

            Text(mission.aiCoachMessage)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(.white.opacity(0.9))

            HStack(spacing: Theme.Spacing.sm) {
                Label("Confidence \(mission.confidenceScore)%", systemImage: "chart.line.uptrend.xyaxis")
                if let nextCheck = mission.nextCheckAt {
                    Label("Next check \(nextCheck.relativeDescription)", systemImage: "clock")
                }
            }
            .font(Theme.Typography.caption)
            .foregroundStyle(.white.opacity(0.84))

            if !recentMissionEvents.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    ForEach(recentMissionEvents.prefix(2), id: \.id) { event in
                        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
                            Image(systemName: missionEventIcon(event.kind))
                                .foregroundStyle(.white.opacity(0.86))
                                .font(.caption)
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                Text(event.title)
                                    .font(Theme.Typography.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white.opacity(0.95))
                                Text(event.createdAt.relativeDescription)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }
                    }
                }
            }

            if let shareURL = missionShareURL(for: mission) {
                Divider()
                    .overlay(.white.opacity(0.24))

                if AuthManager.shared.isAuthenticated {
                    ShareLink(item: shareURL) {
                        Label("Share Mission Status", systemImage: "square.and.arrow.up")
                            .font(Theme.Typography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.Colors.poolTeal)
                            .padding(.horizontal, Theme.Spacing.sm)
                            .padding(.vertical, Theme.Spacing.xs)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Label("Sign in from My Pools to share mission status links.", systemImage: "person.badge.key.fill")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.missionCardGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.25), radius: 12, x: 0, y: 6)
    }

    private func missionShareURL(for mission: TreatmentMission) -> URL? {
        MissionShareLinkBuilder.makeReadOnlyShareURL(
            poolName: pool?.name ?? "Pool",
            mission: mission,
            latestEvent: recentMissionEvents.first
        )
    }

    // MARK: - Metric Trend

    private var metricTrendCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Chemistry Trajectory")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.xs) {
                    ForEach(ChartMetric.allCases) { metric in
                        Button {
                            if reduceMotion {
                                selectedMetric = metric
                            } else {
                                withAnimation(Theme.Animations.snappy) {
                                    selectedMetric = metric
                                }
                            }
                        } label: {
                            MetricChip(metric: metric, isSelected: selectedMetric == metric)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(metric.rawValue.uppercased()) metric")
                        .accessibilityValue(selectedMetric == metric ? "Selected" : "Not selected")
                    }
                }
            }

            if metricPoints.count < 2 {
                Text("Run at least two tests in this window to unlock the trend line.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Chart(metricPoints) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue.uppercased(), point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.Colors.poolTeal.opacity(0.26), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue.uppercased(), point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(Theme.Colors.poolTeal)

                    if let ideal = selectedMetric.idealRange {
                        RuleMark(y: .value("Min", ideal.lowerBound))
                            .foregroundStyle(Theme.Colors.success.opacity(0.45))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 5]))
                        RuleMark(y: .value("Max", ideal.upperBound))
                            .foregroundStyle(Theme.Colors.success.opacity(0.45))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 5]))
                    }
                }
                .frame(height: 192)
                .chartYAxisLabel(selectedMetric.unit)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) {
                        AxisGridLine().foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme).opacity(0.18))
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Weather Impact

    private var weatherImpactCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Weather Impact")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Spacer()

                Text(displayWeather?.isLive == true ? "Live" : "Unavailable")
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(Theme.Colors.poolTeal.opacity(0.14), in: Capsule())
                    .foregroundStyle(Theme.Colors.poolTeal)
            }

            if let conditions = displayWeather?.conditions {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: weatherSymbol(for: conditions.condition))
                        .font(.title2)
                        .foregroundStyle(Theme.Colors.poolTeal)
                        .symbolEffect(
                            .pulse,
                            options: .repeating,
                            isActive: !reduceMotion
                        )

                    VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                        Text("\(Int(conditions.tempF.rounded()))° • \(conditions.condition.displayName)")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                        Text("Humidity \(Int(conditions.humidity.rounded()))% • UV \(conditions.uvIndex)")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    }

                    Spacer()
                }

                if !weatherAlerts.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        ForEach(weatherAlerts.prefix(2), id: \.title) { alert in
                            HStack(alignment: .top, spacing: Theme.Spacing.xs) {
                                Image(systemName: alert.icon)
                                    .foregroundStyle(alert.severity == .warning ? Theme.Colors.warning : Theme.Colors.poolTeal)
                                    .padding(.top, 2)
                                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                    Text(alert.title)
                                        .font(Theme.Typography.footnote)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                                    Text(alert.message)
                                        .font(Theme.Typography.caption)
                                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                                }
                            }
                        }
                    }
                }
            } else {
                Text(weatherUnavailableMessage)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                if let weatherDiagnosticDetails {
                    Text(weatherDiagnosticDetails)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Recommendations

    private var recommendationsCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Recommended Moves")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            ForEach(recommendedMoves, id: \.self) { move in
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "sparkle.magnifyingglass")
                        .foregroundStyle(Theme.Colors.poolTeal)
                    Text(move)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    private var recommendedMoves: [String] {
        var moves: [String] = []

        if let conditions = displayWeather?.conditions {
            if conditions.condition.isRainy {
                moves.append("Increase free chlorine target by about 10% before incoming rain.")
            }
            if conditions.uvIndex > 8 {
                moves.append("Schedule a post-sunset FC check for UV-heavy days.")
            }
        }

        if let actions = pool?.latestReading?.dosageOutput?.actions.prefix(2) {
            for action in actions {
                moves.append("\(action.chemical.label): \(action.amountFriendly)")
            }
        }

        if moves.isEmpty {
            moves.append("Everything is stable. Keep your normal testing cadence.")
            moves.append("Live weather data is unavailable; weather-specific adjustments will appear when connected.")
        }

        return moves
    }

    // MARK: - Derived Metrics

    private var stabilityScore: Int {
        guard !filteredReadings.isEmpty else { return 0 }

        var totalChecks = 0
        var inRangeChecks = 0

        for reading in filteredReadings {
            for metric in ChartMetric.allCases {
                guard let range = metric.idealRange,
                      let value = metric.extractor(reading) else { continue }
                totalChecks += 1
                if range.contains(value) {
                    inRangeChecks += 1
                }
            }
        }

        guard totalChecks > 0 else { return 0 }
        return Int((Double(inRangeChecks) / Double(totalChecks)) * 100.0)
    }

    private var consistencyLabel: String {
        guard !filteredReadings.isEmpty else { return "Run your first test to establish a baseline" }

        let testsPerWeek = (Double(filteredReadings.count) / Double(max(selectedWindow.days, 1))) * 7.0
        if testsPerWeek >= 2.5 { return "Excellent testing cadence" }
        if testsPerWeek >= 1.5 { return "Steady weekly testing rhythm" }
        return "Increase test frequency for stronger trend confidence"
    }

    private var metricDelta: Double? {
        guard let first = metricPoints.first?.value,
              let last = metricPoints.last?.value,
              metricPoints.count >= 2 else {
            return nil
        }
        return last - first
    }

    private func deltaDescription(_ delta: Double) -> String {
        let sign = delta >= 0 ? "+" : ""
        let unit = selectedMetric.unit.isEmpty ? "" : " \(selectedMetric.unit)"
        return "\(selectedMetric.rawValue.uppercased()) trend \(sign)\(delta.formatted(.number.precision(.fractionLength(1))))\(unit)"
    }

    // MARK: - Weather

    private var displayWeather: (conditions: WeatherConditions, isLive: Bool)? {
        if let pool,
           let latitude = pool.locationLat,
           let longitude = pool.locationLon,
           let live = weatherService.liveConditions(for: latitude, longitude: longitude) {
            return (live, true)
        }

        return nil
    }

    private var weatherUnavailableMessage: String {
        let hasPool = pool != nil
        let hasCoordinates = (pool?.locationLat != nil && pool?.locationLon != nil)
        return WeatherAvailabilityCopy.unavailableMessage(
            context: .insights,
            hasPool: hasPool,
            hasCoordinates: hasCoordinates,
            lastError: weatherService.lastError
        )
    }

    private var weatherDiagnosticDetails: String? {
        weatherService.diagnosticDetailsForDisplay
    }

    private func refreshWeather(for pool: Pool?) {
        guard let pool else {
            weatherService.clearCachedConditions()
            weatherAlerts = []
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
            } else {
                weatherAlerts = []
            }
        }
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

    private func refreshMissionSnapshot() {
        guard let pool else {
            activeMission = nil
            recentMissionEvents = []
            return
        }

        let poolId = pool.id
        let slamRaw = TreatmentMissionType.slam.rawValue
        let activeRaw = TreatmentMissionStatus.active.rawValue
        let missionDescriptor = FetchDescriptor<TreatmentMission>(
            predicate: #Predicate { mission in
                mission.poolId == poolId &&
                mission.typeRaw == slamRaw &&
                mission.statusRaw == activeRaw
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        activeMission = (try? modelContext.fetch(missionDescriptor))?.first
        guard let mission = activeMission else {
            recentMissionEvents = []
            return
        }

        let eventDescriptor = FetchDescriptor<TreatmentMissionEvent>(
            predicate: #Predicate { event in
                event.poolId == poolId
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let poolEvents = (try? modelContext.fetch(eventDescriptor)) ?? []
        recentMissionEvents = poolEvents
            .filter { $0.mission?.id == mission.id }
            .prefix(4)
            .map { $0 }
    }

    private func missionEventIcon(_ kind: MissionEventKind) -> String {
        switch kind {
        case .missionStarted: "flag.fill"
        case .testLogged: "testtube.2"
        case .chemicalAdded: "drop.fill"
        case .note: "note.text"
        case .phaseAdvanced: "arrow.triangle.2.circlepath"
        case .missionCompleted: "checkmark.seal.fill"
        }
    }
}

private enum InsightsWindow: String, CaseIterable, Identifiable {
    case sevenDays
    case thirtyDays
    case ninetyDays

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sevenDays: "7D"
        case .thirtyDays: "30D"
        case .ninetyDays: "90D"
        }
    }

    var days: Int {
        switch self {
        case .sevenDays: 7
        case .thirtyDays: 30
        case .ninetyDays: 90
        }
    }
}

private struct InsightPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

private struct WindowChip: View {
    let title: String
    let isSelected: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(isSelected ? Theme.Colors.selectedChipText : Theme.Colors.adaptiveTextSecondary(colorScheme))
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .background {
                Capsule()
                    .fill(isSelected ? AnyShapeStyle(Theme.Colors.ctaGradient) : AnyShapeStyle(Theme.Colors.chipSurface(colorScheme)))
                    .overlay {
                        Capsule()
                            .stroke(Theme.Colors.chipStroke(colorScheme), lineWidth: isSelected ? 0 : 0.8)
                    }
            }
            .shadow(color: Theme.Colors.chipShadow(isSelected: isSelected), radius: 8, x: 0, y: 4)
    }
}

private struct MetricChip: View {
    let metric: ChartMetric
    let isSelected: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(metric.rawValue.uppercased())
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(isSelected ? Theme.Colors.selectedChipText : Theme.Colors.adaptiveTextSecondary(colorScheme))
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .background {
                Capsule()
                    .fill(isSelected ? AnyShapeStyle(Theme.Colors.ctaGradient) : AnyShapeStyle(Theme.Colors.chipSurface(colorScheme)))
                    .overlay {
                        Capsule()
                            .stroke(Theme.Colors.chipStroke(colorScheme), lineWidth: isSelected ? 0 : 0.8)
                    }
            }
            .shadow(color: Theme.Colors.chipShadow(isSelected: isSelected), radius: 8, x: 0, y: 4)
    }
}

private struct InsightPill: View {
    let text: String
    let tint: Color

    var body: some View {
        HStack(spacing: Theme.Spacing.xxxs) {
            Image(systemName: "arrow.up.right")
            Text(text)
        }
        .font(Theme.Typography.caption)
        .foregroundStyle(.white)
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .background(tint.opacity(0.28), in: Capsule())
    }
}

#Preview("Insights • Variant A") {
    let appState = AppState()
    appState.themeVariant = .variantA
    ThemeVariant.current = .variantA

    return NavigationStack {
        InsightsView(appState: appState)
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

#Preview("Insights • Variant B") {
    let appState = AppState()
    appState.themeVariant = .variantB
    ThemeVariant.current = .variantB

    return NavigationStack {
        InsightsView(appState: appState)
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
