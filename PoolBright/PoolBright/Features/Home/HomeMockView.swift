//
//  HomeMockView.swift
//  PoolBright
//
//  Re-imagined home experience — single-screen daily companion.
//  Inspired by Google Health / Apple Fitness density, with PoolBright's
//  aqua-and-sand palette layered on top.
//
//  This file is intentionally self-contained: its own `Tokens` enum,
//  inline sample data, and no SwiftData dependency. The deliverable is
//  a mockup, not a production view — wire it to real data later.
//

import SwiftUI
import Charts

// MARK: - Design Tokens

/// Local token set for the mock so the rest of the app can keep using
/// `Theme.swift` while we iterate on this re-imagine.
enum Tokens {

    // MARK: Colors
    enum Colors {
        // Backgrounds
        static let bgLight       = Color(hex: "F7FAFB")
        static let bgDark        = Color(hex: "0E1418")
        static let surfaceLight  = Color.white
        static let surfaceDark   = Color(hex: "161C20")

        // Brand
        static let primaryAqua   = Color(hex: "2BA8C9")
        static let deepPool      = Color(hex: "0F4C5C")
        static let sandAccent    = Color(hex: "F2E6D0")

        // Status tones
        static let mintOk        = Color(hex: "7FD1A8")
        static let amberWatch    = Color(hex: "F2C063")
        static let coralAct      = Color(hex: "EF7D6A")
        static let slateNeutral  = Color(hex: "8AA0A8")

        // Text
        static let textPrimaryLight   = Color(hex: "0F1A1F")
        static let textPrimaryDark    = Color(hex: "E8EEF1")
        static let textSecondaryLight = Color(hex: "5C6E76")
        static let textSecondaryDark  = Color(hex: "9AAAB2")

        // Adaptive helpers
        static func bg(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? bgDark : bgLight
        }
        static func surface(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? surfaceDark : surfaceLight
        }
        static func textPrimary(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? textPrimaryDark : textPrimaryLight
        }
        static func textSecondary(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? textSecondaryDark : textSecondaryLight
        }
    }

    // MARK: Spacing
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs:  CGFloat = 8
        static let sm:  CGFloat = 12
        static let md:  CGFloat = 16
        static let lg:  CGFloat = 20
        static let xl:  CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: Radii
    enum Radii {
        static let card: CGFloat = 20
        static let tile: CGFloat = 16
        static let pill: CGFloat = 999
    }

    // MARK: Typography
    enum Typography {
        static let scoreNumber  = Font.system(size: 64, weight: .semibold, design: .rounded)
        static let vitalNumber  = Font.system(size: 24, weight: .semibold, design: .rounded)
        static let sectionTitle = Font.system(size: 20, weight: .semibold, design: .default)
        static let cardTitle    = Font.system(size: 17, weight: .semibold, design: .default)
        static let body         = Font.system(size: 15, weight: .regular, design: .default)
        static let caption      = Font.system(size: 13, weight: .regular, design: .default)
        static let pill         = Font.system(size: 12, weight: .semibold, design: .default)
    }

    // MARK: Shadow
    static let cardShadow = Shadow(color: .black.opacity(0.06), radius: 16, x: 0, y: 4)

    struct Shadow {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }
}

// MARK: - Domain Types (mock-only)

enum StatusTone {
    case ok, watch, act, neutral

    var color: Color {
        switch self {
        case .ok:      return Tokens.Colors.mintOk
        case .watch:   return Tokens.Colors.amberWatch
        case .act:     return Tokens.Colors.coralAct
        case .neutral: return Tokens.Colors.slateNeutral
        }
    }

    var label: String {
        switch self {
        case .ok:      return "In range"
        case .watch:   return "Watch"
        case .act:     return "Add now"
        case .neutral: return "—"
        }
    }
}

struct VitalSample: Identifiable {
    let id = UUID()
    let day: Int
    let value: Double
}

struct VitalReading: Identifiable {
    let id = UUID()
    let name: String
    let value: String
    let unit: String?
    let tone: StatusTone
    let history: [VitalSample]
    let icon: String
}

struct DoseEntry: Identifiable {
    let id = UUID()
    let chemical: String
    let amount: String
    let timestamp: String
    let delta: String
    let deltaPositive: Bool
}

struct Mission: Identifiable {
    let id = UUID()
    let title: String
    let duration: String
    let icon: String
    let gradient: [Color]
}

// MARK: - Mock Data

@Observable
final class HomeMockState {
    let poolName = "Backyard Pool"
    let lastTested = "Tested 4 hrs ago"

    let score = 87
    let scoreLabel = "Excellent"

    let sanitizerPct = 0.62
    let phPct        = 0.95
    let stabilizerPct = 0.88

    let insightHeadline = "Chlorine dropped overnight"
    let insightBody     = "Yesterday hit 94°F — your sanitizer burned off faster than usual. Add 12 oz of liquid chlorine tonight to stay ahead."
    let insightCta      = "Add 12 oz to log"

    var animateScore = false

    let vitals: [VitalReading] = [
        .init(name: "FC", value: "2.4", unit: "ppm", tone: .watch,
              history: VitalReading.fcHistory, icon: "drop.fill"),
        .init(name: "pH", value: "7.6", unit: "",    tone: .ok,
              history: VitalReading.phHistory, icon: "circle.lefthalf.filled"),
        .init(name: "TA", value: "90",  unit: "ppm", tone: .ok,
              history: VitalReading.taHistory, icon: "wave.3.right"),
        .init(name: "CYA", value: "50", unit: "ppm", tone: .ok,
              history: VitalReading.cyaHistory, icon: "shield.lefthalf.filled"),
        .init(name: "CC",  value: "0.2", unit: "ppm", tone: .ok,
              history: VitalReading.ccHistory, icon: "sparkles"),
        .init(name: "Salt", value: "—", unit: nil, tone: .neutral,
              history: [], icon: "circle.dashed")
    ]

    let recentDoses: [DoseEntry] = [
        .init(chemical: "Liquid chlorine", amount: "16 oz",
              timestamp: "Tue 6:42 PM", delta: "+2.4 ppm FC", deltaPositive: true),
        .init(chemical: "Cyanuric acid",   amount: "4 lbs",
              timestamp: "Sat 9:10 AM",  delta: "+20 ppm CYA", deltaPositive: true),
        .init(chemical: "Muriatic acid",   amount: "12 oz",
              timestamp: "Fri 7:55 PM",  delta: "−0.2 pH",     deltaPositive: false)
    ]

    let missions: [Mission] = [
        .init(title: "Shock & Swim", duration: "≈ 36 hrs", icon: "bolt.fill",
              gradient: [Color(hex: "2BA8C9"), Color(hex: "0F4C5C")]),
        .init(title: "Algae recovery", duration: "3 days",  icon: "leaf.fill",
              gradient: [Color(hex: "7FD1A8"), Color(hex: "0F4C5C")]),
        .init(title: "Open for season", duration: "2 days", icon: "sun.max.fill",
              gradient: [Color(hex: "F2C063"), Color(hex: "EF7D6A")]),
        .init(title: "Vacation mode", duration: "7 days",  icon: "airplane",
              gradient: [Color(hex: "2BA8C9"), Color(hex: "7FD1A8")])
    ]
}

extension VitalReading {
    static let fcHistory:  [VitalSample] = (0..<7).map { .init(day: $0,
        value: [4.8, 4.4, 4.0, 3.6, 3.1, 2.7, 2.4][$0]) }
    static let phHistory:  [VitalSample] = (0..<7).map { .init(day: $0,
        value: [7.5, 7.5, 7.6, 7.7, 7.6, 7.6, 7.6][$0]) }
    static let taHistory:  [VitalSample] = (0..<7).map { .init(day: $0,
        value: [82, 84, 86, 88, 88, 90, 90][$0]) }
    static let cyaHistory: [VitalSample] = (0..<7).map { .init(day: $0,
        value: [30, 30, 50, 50, 50, 50, 50][$0]) }
    static let ccHistory:  [VitalSample] = (0..<7).map { .init(day: $0,
        value: [0.0, 0.1, 0.0, 0.2, 0.1, 0.2, 0.2][$0]) }
}

// MARK: - Reusable Components

/// Big animated donut showing the overall pool score.
struct PoolScoreDonut: View {
    let score: Int
    let label: String
    var animateOnAppear: Bool = true

    @Environment(\.colorScheme) private var scheme
    @State private var animatedFraction: Double = 0

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(
                    Tokens.Colors.primaryAqua.opacity(scheme == .dark ? 0.18 : 0.12),
                    lineWidth: 18
                )

            // Score arc
            Circle()
                .trim(from: 0, to: animatedFraction)
                .stroke(
                    AngularGradient(
                        colors: [
                            Tokens.Colors.primaryAqua,
                            Tokens.Colors.deepPool,
                            Tokens.Colors.primaryAqua
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 18, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 4) {
                Text("\(Int(animatedFraction * Double(score)))")
                    .font(Tokens.Typography.scoreNumber)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                    .contentTransition(.numericText())
                Text(label)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Tokens.Colors.primaryAqua)
                Text("/ 100")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
            }
        }
        .frame(width: 200, height: 200)
        .onAppear {
            guard animateOnAppear else {
                animatedFraction = Double(score) / 100
                return
            }
            withAnimation(.easeOut(duration: 0.9)) {
                animatedFraction = Double(score) / 100
            }
        }
    }
}

/// One of three small concentric balance rings under the hero donut.
struct BalanceRing: View {
    let metric: String
    let percent: Double
    let color: Color

    @Environment(\.colorScheme) private var scheme
    @State private var animated: Double = 0

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.18), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: animated)
                    .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(percent * 100))")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
            }
            .frame(width: 60, height: 60)
            Text(metric)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Tokens.Colors.textSecondary(scheme))
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(0.1)) {
                animated = percent
            }
        }
    }
}

/// 2-up tile showing one chemistry value, status pill, and 7-day sparkline.
struct VitalTile: View {
    let reading: VitalReading

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sm) {
            HStack {
                Image(systemName: reading.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(reading.tone.color)
                Text(reading.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                Spacer()
                StatusPill(label: reading.tone.label, tone: reading.tone)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(reading.value)
                    .font(Tokens.Typography.vitalNumber)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                if let unit = reading.unit, !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                }
            }

            sparkline
                .frame(height: 28)
        }
        .padding(Tokens.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tokens.Colors.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.tile))
        .shadow(color: Tokens.cardShadow.color,
                radius: Tokens.cardShadow.radius,
                x: Tokens.cardShadow.x, y: Tokens.cardShadow.y)
    }

    @ViewBuilder
    private var sparkline: some View {
        if reading.history.isEmpty {
            RoundedRectangle(cornerRadius: 4)
                .fill(reading.tone.color.opacity(0.12))
        } else {
            Chart(reading.history) { sample in
                LineMark(
                    x: .value("Day", sample.day),
                    y: .value("Value", sample.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(reading.tone.color)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))

                AreaMark(
                    x: .value("Day", sample.day),
                    y: .value("Value", sample.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [reading.tone.color.opacity(0.28), .clear],
                        startPoint: .top, endPoint: .bottom
                    )
                )
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartPlotStyle { $0.background(.clear) }
        }
    }
}

/// Carousel cell — guided treatment plan (Shock & Swim, etc.).
struct MissionCard: View {
    let mission: Mission

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: mission.gradient,
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))

            // Decorative orb
            Circle()
                .fill(Color.white.opacity(0.10))
                .frame(width: 140, height: 140)
                .offset(x: 110, y: 30)

            VStack(alignment: .leading, spacing: Tokens.Spacing.xs) {
                Image(systemName: mission.icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.18), in: Circle())

                Spacer(minLength: Tokens.Spacing.lg)

                Text(mission.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                Text(mission.duration)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(Tokens.Spacing.md)
        }
        .frame(width: 180, height: 160)
    }
}

/// Single dose log row — chemical, amount, timestamp, delta chip.
struct DoseLogRow: View {
    let entry: DoseEntry

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: Tokens.Spacing.sm) {
            Image(systemName: "drop.halffull")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Tokens.Colors.primaryAqua)
                .frame(width: 36, height: 36)
                .background(Tokens.Colors.primaryAqua.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("\(entry.amount) \(entry.chemical)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                Text(entry.timestamp)
                    .font(.system(size: 12))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
            }

            Spacer()

            Text(entry.delta)
                .font(Tokens.Typography.pill)
                .foregroundStyle(entry.deltaPositive
                                 ? Tokens.Colors.mintOk
                                 : Tokens.Colors.coralAct)
                .padding(.horizontal, Tokens.Spacing.sm)
                .padding(.vertical, 6)
                .background(
                    (entry.deltaPositive
                     ? Tokens.Colors.mintOk
                     : Tokens.Colors.coralAct).opacity(0.14),
                    in: Capsule()
                )
        }
        .padding(.vertical, Tokens.Spacing.xs)
    }
}

/// Pill describing chemistry state — In range / Watch / Add now / —
struct StatusPill: View {
    let label: String
    let tone: StatusTone

    var body: some View {
        Text(label)
            .font(Tokens.Typography.pill)
            .foregroundStyle(tone.color.opacity(0.92))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(tone.color.opacity(0.14), in: Capsule())
    }
}

// MARK: - Today Screen

struct TodayMockView: View {
    @State private var state = HomeMockState()
    @Environment(\.colorScheme) private var scheme

    private let columns = [
        GridItem(.flexible(), spacing: Tokens.Spacing.sm),
        GridItem(.flexible(), spacing: Tokens.Spacing.sm)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.lg) {
                header
                heroCard
                actionRow
                sectionTitle("Here's how your pool is today")
                insightCard
                sectionTitle("Vitals")
                vitalsGrid
                sectionTitle("Recent doses")
                recentDosesList
                Color.clear.frame(height: Tokens.Spacing.xxl)
            }
            .padding(.horizontal, Tokens.Spacing.lg)
            .padding(.top, Tokens.Spacing.md)
        }
        .background(Tokens.Colors.bg(scheme).ignoresSafeArea())
    }

    // MARK: header
    private var header: some View {
        HStack(spacing: Tokens.Spacing.sm) {
            Circle()
                .fill(LinearGradient(
                    colors: [Tokens.Colors.primaryAqua, Tokens.Colors.deepPool],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: "drop.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                )

            VStack(alignment: .leading, spacing: 0) {
                Text(state.poolName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                Text(state.lastTested)
                    .font(.system(size: 12))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
            }

            Spacer()

            Button { } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                    .padding(8)
                    .background(Tokens.Colors.surface(scheme), in: Circle())
                    .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
            }
        }
    }

    // MARK: hero
    private var heroCard: some View {
        VStack(spacing: Tokens.Spacing.lg) {
            PoolScoreDonut(score: state.score, label: state.scoreLabel)

            HStack(spacing: Tokens.Spacing.xl) {
                BalanceRing(metric: "Sanitizer",
                            percent: state.sanitizerPct,
                            color: Tokens.Colors.primaryAqua)
                BalanceRing(metric: "pH / TA",
                            percent: state.phPct,
                            color: Tokens.Colors.mintOk)
                BalanceRing(metric: "Stabilizer",
                            percent: state.stabilizerPct,
                            color: Tokens.Colors.amberWatch)
            }
        }
        .padding(.vertical, Tokens.Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Tokens.Colors.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))
        .shadow(color: Tokens.cardShadow.color,
                radius: Tokens.cardShadow.radius,
                x: Tokens.cardShadow.x, y: Tokens.cardShadow.y)
    }

    // MARK: action row
    private var actionRow: some View {
        HStack(spacing: Tokens.Spacing.sm) {
            Button { } label: {
                Label("Log reading", systemImage: "plus")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Tokens.Colors.primaryAqua, in: Capsule())
                    .foregroundStyle(.white)
            }
            Button { } label: {
                Label("Start mission", systemImage: "flag.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .overlay(
                        Capsule().stroke(Tokens.Colors.primaryAqua, lineWidth: 1.5)
                    )
                    .foregroundStyle(Tokens.Colors.primaryAqua)
            }
        }
    }

    // MARK: insight card
    private var insightCard: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sm) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Tokens.Colors.primaryAqua)
                Text(state.insightHeadline)
                    .font(Tokens.Typography.cardTitle)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
            }
            Text(state.insightBody)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Button { } label: {
                    Text(state.insightCta)
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, Tokens.Spacing.md)
                        .padding(.vertical, 10)
                        .background(Tokens.Colors.primaryAqua.opacity(0.14),
                                    in: Capsule())
                        .foregroundStyle(Tokens.Colors.deepPool)
                }
            }
        }
        .padding(Tokens.Spacing.md)
        .background(Tokens.Colors.sandAccent.opacity(scheme == .dark ? 0.10 : 0.55))
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))
        .overlay(
            RoundedRectangle(cornerRadius: Tokens.Radii.card)
                .stroke(Tokens.Colors.primaryAqua.opacity(0.16), lineWidth: 1)
        )
    }

    // MARK: vitals grid
    private var vitalsGrid: some View {
        LazyVGrid(columns: columns, spacing: Tokens.Spacing.sm) {
            ForEach(state.vitals) { reading in
                VitalTile(reading: reading)
            }
        }
    }

    // MARK: recent doses
    private var recentDosesList: some View {
        VStack(spacing: 0) {
            ForEach(Array(state.recentDoses.enumerated()), id: \.element.id) { idx, entry in
                DoseLogRow(entry: entry)
                if idx < state.recentDoses.count - 1 {
                    Divider().opacity(0.5)
                }
            }
        }
        .padding(.horizontal, Tokens.Spacing.md)
        .padding(.vertical, Tokens.Spacing.xs)
        .background(Tokens.Colors.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))
        .shadow(color: Tokens.cardShadow.color,
                radius: Tokens.cardShadow.radius,
                x: Tokens.cardShadow.x, y: Tokens.cardShadow.y)
    }

    // MARK: section title
    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.sectionTitle)
            .foregroundStyle(Tokens.Colors.textPrimary(scheme))
            .padding(.top, Tokens.Spacing.xs)
    }
}

// MARK: - Log Screen (stretch)

struct LogMockView: View {
    @State private var state = HomeMockState()
    @State private var fc: String = ""
    @State private var pH: String = ""
    @State private var showMore = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.lg) {
                header

                fastEntryCard

                Text("Treatment missions")
                    .font(Tokens.Typography.sectionTitle)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))

                missionCarousel

                Text("Recent activity")
                    .font(Tokens.Typography.sectionTitle)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))

                VStack(spacing: 0) {
                    ForEach(Array(state.recentDoses.enumerated()), id: \.element.id) { idx, entry in
                        DoseLogRow(entry: entry)
                        if idx < state.recentDoses.count - 1 {
                            Divider().opacity(0.5)
                        }
                    }
                }
                .padding(.horizontal, Tokens.Spacing.md)
                .padding(.vertical, Tokens.Spacing.xs)
                .background(Tokens.Colors.surface(scheme))
                .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))
                .shadow(color: Tokens.cardShadow.color,
                        radius: Tokens.cardShadow.radius,
                        x: Tokens.cardShadow.x, y: Tokens.cardShadow.y)

                Color.clear.frame(height: Tokens.Spacing.xxl)
            }
            .padding(.horizontal, Tokens.Spacing.lg)
            .padding(.top, Tokens.Spacing.md)
        }
        .background(Tokens.Colors.bg(scheme).ignoresSafeArea())
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Log a reading")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                Text("Just FC and pH gets you most of the way.")
                    .font(.system(size: 13))
                    .foregroundStyle(Tokens.Colors.textSecondary(scheme))
            }
            Spacer()
        }
    }

    private var fastEntryCard: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.md) {
            HStack(spacing: Tokens.Spacing.sm) {
                fastField(label: "FC", placeholder: "2.4", text: $fc, unit: "ppm")
                fastField(label: "pH", placeholder: "7.6", text: $pH, unit: "")
            }

            Button { withAnimation { showMore.toggle() } } label: {
                HStack {
                    Image(systemName: showMore ? "minus.circle.fill" : "plus.circle.fill")
                    Text(showMore ? "Hide extras" : "+ More (TA, CYA, CC, Salt)")
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Tokens.Colors.primaryAqua)
            }

            if showMore {
                HStack(spacing: Tokens.Spacing.sm) {
                    fastField(label: "TA",  placeholder: "90", text: .constant(""), unit: "ppm")
                    fastField(label: "CYA", placeholder: "50", text: .constant(""), unit: "ppm")
                }
                HStack(spacing: Tokens.Spacing.sm) {
                    fastField(label: "CC",   placeholder: "0.2", text: .constant(""), unit: "ppm")
                    fastField(label: "Salt", placeholder: "—",   text: .constant(""), unit: "ppm")
                }
            }

            Button { } label: {
                Text("Save reading")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Tokens.Colors.primaryAqua, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(Tokens.Spacing.md)
        .background(Tokens.Colors.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radii.card))
        .shadow(color: Tokens.cardShadow.color,
                radius: Tokens.cardShadow.radius,
                x: Tokens.cardShadow.x, y: Tokens.cardShadow.y)
    }

    private func fastField(label: String,
                           placeholder: String,
                           text: Binding<String>,
                           unit: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Tokens.Colors.textSecondary(scheme))
            HStack(alignment: .firstTextBaseline) {
                TextField(placeholder, text: text)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .keyboardType(.decimalPad)
                    .foregroundStyle(Tokens.Colors.textPrimary(scheme))
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 12))
                        .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Tokens.Spacing.sm)
            .background(Tokens.Colors.bg(scheme),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var missionCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Tokens.Spacing.sm) {
                ForEach(state.missions) { mission in
                    MissionCard(mission: mission)
                }
            }
        }
    }
}

// MARK: - Tab Container

struct HomeMockContainer: View {
    @State private var tab: Tab = .today
    @Environment(\.colorScheme) private var scheme

    enum Tab: String, CaseIterable {
        case today = "Today"
        case log   = "Log"
        case trends = "Trends"
        case pool  = "Pool"

        var icon: String {
            switch self {
            case .today:  return "drop.fill"
            case .log:    return "square.and.pencil"
            case .trends: return "chart.line.uptrend.xyaxis"
            case .pool:   return "house.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .today:  TodayMockView()
                case .log:    LogMockView()
                case .trends: PlaceholderScreen(title: "Trends",
                                                subtitle: "7 / 30 / 90-day chemistry history coming next.")
                case .pool:   PlaceholderScreen(title: "Pool",
                                                subtitle: "Equipment, sharing, and connected toggles live here.")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            tabBar
        }
        .background(Tokens.Colors.bg(scheme).ignoresSafeArea())
    }

    private var tabBar: some View {
        HStack {
            ForEach(Tab.allCases, id: \.self) { item in
                Button {
                    withAnimation(.snappy) { tab = item }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(item.rawValue)
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(tab == item
                                     ? Tokens.Colors.primaryAqua
                                     : Tokens.Colors.textSecondary(scheme))
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, Tokens.Spacing.md)
        .background(
            Tokens.Colors.surface(scheme).opacity(0.95),
            in: RoundedRectangle(cornerRadius: 28)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.black.opacity(0.05), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.08), radius: 18, y: 6)
        .padding(.horizontal, Tokens.Spacing.lg)
        .padding(.bottom, Tokens.Spacing.xs)
    }
}

private struct PlaceholderScreen: View {
    let title: String
    let subtitle: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: Tokens.Spacing.sm) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 36))
                .foregroundStyle(Tokens.Colors.primaryAqua)
            Text(title)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Tokens.Colors.textPrimary(scheme))
            Text(subtitle)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Colors.textSecondary(scheme))
                .multilineTextAlignment(.center)
                .padding(.horizontal, Tokens.Spacing.xl)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Colors.bg(scheme))
    }
}

// MARK: - Public entry

struct HomeMockView: View {
    var body: some View {
        HomeMockContainer()
    }
}

// MARK: - Previews

#Preview("Today — Light") {
    TodayMockView()
        .preferredColorScheme(.light)
}

#Preview("Today — Dark") {
    TodayMockView()
        .preferredColorScheme(.dark)
}

#Preview("Log — Light") {
    LogMockView()
        .preferredColorScheme(.light)
}

#Preview("Tabbed mock") {
    HomeMockView()
}
