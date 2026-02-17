---
name: ios-design
description: Create distinctive, production-grade iOS interfaces with high design quality using SwiftUI. Use this skill when building iOS apps, screens, components, or views (examples include app screens, tab bars, navigation flows, onboarding, cards, lists, dashboards, or when styling/beautifying any SwiftUI UI). Generates creative, polished SwiftUI code that avoids generic AI aesthetics while respecting Apple's Human Interface Guidelines foundation.
license: MIT
---

This skill guides creation of distinctive, production-grade iOS interfaces that avoid generic "AI slop" aesthetics while building on Apple's design foundation. Implement real working SwiftUI code with exceptional attention to aesthetic details and creative choices.

## References

For detailed implementations, see:

- **Navigation patterns**: `references/navigation.md` - NavigationStack, routing, tabs, sheets, deep linking
- **Onboarding flows**: `references/onboarding.md` - ScrollView-based, permissions, coach marks
- **Animations**: `references/animations.md` - PhaseAnimator, KeyframeAnimator, transitions
- **Components**: `references/components.md` - Buttons, cards, inputs, list rows
- **Patterns**: `references/patterns.md` - Presets, colors, spacing systems

## Design Thinking

Before coding, commit to a BOLD aesthetic direction:

- **Purpose**: What problem does this solve? Who uses it?
- **Tone**: minimal/zen, bold/expressive, playful/delightful, editorial, luxury/refined, utilitarian, organic, geometric, dark-mode-native, vibrant
- **Differentiation**: What's the signature detail users remember?

## iOS Aesthetics Guidelines

### Typography

- SF Pro weights from Ultralight to Black—use intentionally
- Custom fonts for display text, SF Pro for body
- Always support Dynamic Type accessibility
- Use `.largeTitle`, `.title`, `.headline`, `.body` as starting points

### Color & Theme

- 2-4 primary colors max: one dominant, one accent
- Dark mode as first-class, not inverted afterthought
- Use `LinearGradient`, `RadialGradient` for depth (avoid purple-to-blue cliché)
- Materials (`.ultraThinMaterial`, `.regularMaterial`) for layering

### Motion (iOS 17+)

- **Spring animations**: `.spring(response: 0.3-0.6, dampingFraction: 0.5-0.8)`
- **PhaseAnimator**: Multi-step discrete state animations
- **KeyframeAnimator**: Timeline-based with per-property curves
- **Symbol effects**: `.symbolEffect(.bounce)`, `.symbolEffect(.pulse)`
- **Staggered reveals**: `delay(Double(index) * 0.05)` for cascade

### Spatial Composition

- Generous padding: 24, 32, 48pt for section spacing
- Asymmetric layouts, grid-breaking, intentional negative space
- Z-depth with `ZStack`, shadow hierarchies
- Use `.ignoresSafeArea()` for full-bleed impact when appropriate

### Visual Details

- SF Symbols with rendering modes (`.hierarchical`, `.palette`, `.multicolor`)
- Multiple layered shadows for depth
- Consistent corner radii (12, 16, 20, 24) with `.continuous` style
- Haptics on key interactions

## Navigation (iOS 17+/18+)

```swift
// Type-safe routing
enum Route: Hashable {
    case detail(id: String)
    case profile(user: User)

    @ViewBuilder var destination: some View {
        switch self {
        case .detail(let id): DetailView(id: id)
        case .profile(let user): ProfileView(user: user)
        }
    }
}

struct AppView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeView()
                .navigationDestination(for: Route.self) { $0.destination }
        }
    }
}
```

See `references/navigation.md` for TabView patterns, sheets, deep linking.

## Onboarding (iOS 17+)

Use ScrollView with `scrollPosition` instead of TabView for control:

```swift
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
.scrollDisabled(true) // Control via buttons
```

See `references/onboarding.md` for full patterns.

## Animations (iOS 17+)

```swift
// PhaseAnimator for multi-step
.phaseAnimator([false, true]) { content, phase in
    content
        .scaleEffect(phase ? 1.2 : 1.0)
        .opacity(phase ? 0.7 : 1.0)
}

// KeyframeAnimator for timeline
.keyframeAnimator(initialValue: Values(), trigger: trigger) { content, value in
    content.scaleEffect(value.scale)
} keyframes: { _ in
    KeyframeTrack(\.scale) {
        SpringKeyframe(1.5, duration: 0.2)
        SpringKeyframe(1.0, duration: 0.2)
    }
}
```

See `references/animations.md` for comprehensive patterns.

## Anti-Patterns

NEVER create generic iOS aesthetics:

- Default blue tint everywhere
- System gray backgrounds without personality
- Stock SF Symbols without customization
- Predictable `.listStyle(.insetGrouped)` without styling
- Cookie-cutter navigation patterns
- Ignoring dark mode

## Quick Reference

```swift
// Animation presets
Animation.spring(response: 0.3, dampingFraction: 0.7) // snappy
Animation.spring(response: 0.5, dampingFraction: 0.85) // smooth
Animation.spring(response: 0.4, dampingFraction: 0.5) // bouncy

// Shadow layering
.shadow(color: .black.opacity(0.08), radius: 20, y: 10)
.shadow(color: .black.opacity(0.04), radius: 5, y: 2)

// Spacing system
let spacing: (xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48)

// Radius system
let radius: (sm: 8, md: 12, lg: 16, xl: 20, xxl: 24)
```

Remember: Apple provides excellent defaults. Build something that feels both native AND distinctive.
