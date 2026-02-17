# Onboarding Patterns (iOS 17+/18+)

## Modern ScrollView-Based Onboarding (iOS 17+)

The preferred approach for iOS 17+ uses ScrollView with ScrollPosition instead of TabView for better control.

```swift
struct OnboardingView: View {
    @State private var currentPage: OnboardingPage.ID?
    @State private var hasCompletedOnboarding = false
    @Binding var showOnboarding: Bool

    let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "sparkles",
            title: "Welcome",
            description: "Discover amazing features",
            color: .blue
        ),
        OnboardingPage(
            icon: "heart.fill",
            title: "Personalized",
            description: "Content tailored just for you",
            color: .pink
        ),
        OnboardingPage(
            icon: "bolt.fill",
            title: "Lightning Fast",
            description: "Performance that keeps up",
            color: .orange
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            HStack(spacing: 8) {
                ForEach(pages) { page in
                    Capsule()
                        .fill(currentPage == page.id ? Color.primary : Color.secondary.opacity(0.3))
                        .frame(width: currentPage == page.id ? 24 : 8, height: 8)
                        .animation(.spring(response: 0.3), value: currentPage)
                }
            }
            .padding(.top, 20)

            // Scrollable pages
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages) { page in
                        OnboardingPageView(page: page)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentPage)
            .scrollIndicators(.hidden)
            .scrollDisabled(true) // Prevent manual swiping, use buttons

            // Bottom controls
            VStack(spacing: 16) {
                Button {
                    advanceToNextPage()
                } label: {
                    Text(isLastPage ? "Get Started" : "Continue")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.accent)
                        )
                        .foregroundStyle(.white)
                }

                if !isLastPage {
                    Button("Skip") {
                        completeOnboarding()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .onAppear {
            currentPage = pages.first?.id
        }
    }

    private var isLastPage: Bool {
        currentPage == pages.last?.id
    }

    private func advanceToNextPage() {
        guard let current = currentPage,
              let currentIndex = pages.firstIndex(where: { $0.id == current }) else { return }

        if currentIndex < pages.count - 1 {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                currentPage = pages[currentIndex + 1].id
            }
            HapticType.light.trigger()
        } else {
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        HapticType.success.trigger()
        withAnimation(.spring(response: 0.4)) {
            showOnboarding = false
        }
    }
}

struct OnboardingPage: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let description: String
    let color: Color
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Animated icon
            Image(systemName: page.icon)
                .font(.system(size: 80, weight: .medium))
                .foregroundStyle(page.color.gradient)
                .scaleEffect(appeared ? 1 : 0.5)
                .opacity(appeared ? 1 : 0)

            VStack(spacing: 12) {
                Text(page.title)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)

                Text(page.description)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)
            }
            .padding(.horizontal, 40)

            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
        .onDisappear {
            appeared = false
        }
    }
}
```

## Overlay Presentation Pattern

Present onboarding over main content without disrupting navigation:

```swift
@main
struct MyApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showOnboarding = true

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .overlay {
                    if !hasCompletedOnboarding && showOnboarding {
                        OnboardingView(showOnboarding: $showOnboarding)
                            .transition(.opacity.combined(with: .scale(scale: 1.1)))
                            .onDisappear {
                                hasCompletedOnboarding = true
                            }
                    }
                }
                .animation(.spring(response: 0.5), value: showOnboarding)
        }
    }
}
```

## Phased Animation Onboarding

Use PhaseAnimator for attention-grabbing elements:

```swift
struct AnimatedOnboardingIcon: View {
    enum Phase: CaseIterable {
        case initial, expanded, rotated, settled

        var scale: CGFloat {
            switch self {
            case .initial: return 0.8
            case .expanded: return 1.2
            case .rotated: return 1.1
            case .settled: return 1.0
            }
        }

        var rotation: Angle {
            switch self {
            case .initial: return .degrees(-10)
            case .expanded: return .degrees(5)
            case .rotated: return .degrees(-5)
            case .settled: return .degrees(0)
            }
        }
    }

    let icon: String
    let color: Color

    var body: some View {
        PhaseAnimator(Phase.allCases) { phase in
            Image(systemName: icon)
                .font(.system(size: 80, weight: .medium))
                .foregroundStyle(color.gradient)
                .scaleEffect(phase.scale)
                .rotationEffect(phase.rotation)
        } animation: { phase in
            switch phase {
            case .initial: .spring(response: 0.3, dampingFraction: 0.6)
            case .expanded: .spring(response: 0.4, dampingFraction: 0.5)
            case .rotated: .spring(response: 0.3, dampingFraction: 0.7)
            case .settled: .spring(response: 0.5, dampingFraction: 0.8)
            }
        }
    }
}
```

## Feature Highlight Cards

```swift
struct FeatureHighlightCard: View {
    let icon: String
    let title: String
    let description: String
    let gradient: LinearGradient

    @State private var appeared = false

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(gradient)
                )
                .scaleEffect(appeared ? 1 : 0.5)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background)
                .shadow(color: .black.opacity(0.06), radius: 12, y: 6)
        )
        .opacity(appeared ? 1 : 0)
        .offset(x: appeared ? 0 : -20)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                appeared = true
            }
        }
    }
}

struct FeaturesOnboardingPage: View {
    let features = [
        ("sparkles", "AI Powered", "Smart recommendations"),
        ("bolt.fill", "Lightning Fast", "Instant results"),
        ("lock.shield", "Secure", "Your data protected"),
        ("icloud", "Cloud Sync", "Access everywhere")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's New")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .padding(.horizontal, 20)

            ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                FeatureHighlightCard(
                    icon: feature.0,
                    title: feature.1,
                    description: feature.2,
                    gradient: LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .padding(.horizontal, 20)
                .animation(
                    .spring(response: 0.5, dampingFraction: 0.7)
                    .delay(Double(index) * 0.1),
                    value: true
                )
            }
        }
    }
}
```

## Permission Request Flow

```swift
struct PermissionRequestView: View {
    @State private var notificationsGranted = false
    @State private var locationGranted = false
    @State private var currentStep = 0

    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Icon with animation
            ZStack {
                Circle()
                    .fill(.accent.opacity(0.1))
                    .frame(width: 120, height: 120)

                Image(systemName: currentStep == 0 ? "bell.badge" : "location")
                    .font(.system(size: 48, weight: .medium))
                    .foregroundStyle(.accent)
                    .contentTransition(.symbolEffect(.replace))
            }

            VStack(spacing: 12) {
                Text(currentStep == 0 ? "Stay Updated" : "Find Nearby")
                    .font(.title.weight(.bold))
                    .contentTransition(.numericText())

                Text(currentStep == 0
                    ? "Get notified about important updates"
                    : "Discover content near you"
                )
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 12) {
                Button {
                    requestPermission()
                } label: {
                    Text("Enable")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.accent)
                        )
                        .foregroundStyle(.white)
                }

                Button("Maybe Later") {
                    skipPermission()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .animation(.spring(response: 0.4), value: currentStep)
    }

    private func requestPermission() {
        HapticType.medium.trigger()

        if currentStep == 0 {
            // Request notifications
            // UNUserNotificationCenter.current().requestAuthorization...
            withAnimation {
                currentStep = 1
            }
        } else {
            // Request location
            // CLLocationManager().requestWhenInUseAuthorization()
            onComplete()
        }
    }

    private func skipPermission() {
        if currentStep == 0 {
            withAnimation {
                currentStep = 1
            }
        } else {
            onComplete()
        }
    }
}
```

## Versioned Onboarding with SwiftData

Track which onboarding version user has seen:

```swift
import SwiftData

@Model
class OnboardingState {
    var completedVersion: String
    var completedAt: Date

    init(completedVersion: String) {
        self.completedVersion = completedVersion
        self.completedAt = Date()
    }
}

struct OnboardingManager {
    static let currentVersion = "2.0.0"

    static func shouldShowOnboarding(state: OnboardingState?) -> Bool {
        guard let state else { return true }
        return state.completedVersion < currentVersion
    }
}

// Usage in App
@main
struct MyApp: App {
    @Query private var onboardingState: [OnboardingState]
    @Environment(\.modelContext) private var modelContext

    var body: some Scene {
        WindowGroup {
            ContentView()
                .sheet(isPresented: .constant(shouldShowOnboarding)) {
                    OnboardingView {
                        completeOnboarding()
                    }
                    .interactiveDismissDisabled()
                }
        }
        .modelContainer(for: OnboardingState.self)
    }

    private var shouldShowOnboarding: Bool {
        OnboardingManager.shouldShowOnboarding(state: onboardingState.first)
    }

    private func completeOnboarding() {
        let state = OnboardingState(completedVersion: OnboardingManager.currentVersion)
        modelContext.insert(state)
    }
}
```

## Spotlight/Coach Marks

```swift
struct SpotlightOverlay: View {
    let targetFrame: CGRect
    let title: String
    let description: String
    let onNext: () -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            // Dimmed background with cutout
            Color.black.opacity(0.7)
                .mask(
                    Rectangle()
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .frame(
                                    width: targetFrame.width + 16,
                                    height: targetFrame.height + 16
                                )
                                .position(
                                    x: targetFrame.midX,
                                    y: targetFrame.midY
                                )
                                .blendMode(.destinationOut)
                        )
                )
                .compositingGroup()

            // Tooltip
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))

                HStack {
                    Button("Skip", action: onSkip)
                        .foregroundStyle(.white.opacity(0.7))

                    Spacer()

                    Button("Next", action: onNext)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                }
                .padding(.top, 8)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.accent)
            )
            .frame(width: 280)
            .position(
                x: targetFrame.midX,
                y: targetFrame.maxY + 80
            )
        }
        .ignoresSafeArea()
    }
}
```
