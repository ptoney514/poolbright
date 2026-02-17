# SwiftUI Patterns & Presets

## Haptic Feedback

```swift
enum HapticType {
    case light, medium, heavy, soft, rigid
    case success, warning, error
    case selection

    func trigger() {
        switch self {
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .soft: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .rigid: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        }
    }
}
```

## Animation Presets

```swift
extension Animation {
    // Quick, snappy interactions
    static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.7)

    // Smooth, gentle transitions
    static let smooth = Animation.spring(response: 0.5, dampingFraction: 0.85)

    // Bouncy, playful feedback
    static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.5)

    // Slow, dramatic reveals
    static let dramatic = Animation.spring(response: 0.8, dampingFraction: 0.6)

    // Stagger helper
    static func staggered(index: Int, base: Animation = .smooth) -> Animation {
        base.delay(Double(index) * 0.05)
    }
}
```

## Shadow Presets

```swift
extension View {
    func softShadow() -> some View {
        self.shadow(color: .black.opacity(0.08), radius: 20, y: 10)
            .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
    }

    func cardShadow() -> some View {
        self.shadow(color: .black.opacity(0.12), radius: 16, y: 8)
            .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }

    func floatingShadow() -> some View {
        self.shadow(color: .black.opacity(0.15), radius: 30, y: 15)
            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }

    func subtleShadow() -> some View {
        self.shadow(color: .black.opacity(0.05), radius: 8, y: 4)
    }

    func accentShadow(_ color: Color = .accent) -> some View {
        self.shadow(color: color.opacity(0.3), radius: 12, y: 6)
    }
}
```

## Color Palette Examples

### Warm & Earthy

```swift
extension Color {
    static let warmPrimary = Color(red: 0.85, green: 0.47, blue: 0.02)     // Amber
    static let warmSecondary = Color(red: 0.57, green: 0.25, blue: 0.05)   // Brown
    static let warmBackground = Color(red: 1.0, green: 0.98, blue: 0.92)   // Cream
    static let warmSurface = Color(red: 0.99, green: 0.95, blue: 0.78)     // Light amber
}
```

### Cool & Professional

```swift
extension Color {
    static let coolPrimary = Color(red: 0.01, green: 0.41, blue: 0.63)     // Sky blue
    static let coolSecondary = Color(red: 0.05, green: 0.29, blue: 0.43)   // Deep blue
    static let coolAccent = Color(red: 0.02, green: 0.71, blue: 0.83)      // Cyan
    static let coolBackground = Color(red: 0.94, green: 0.98, blue: 1.0)   // Ice blue
}
```

### Dark & Bold

```swift
extension Color {
    static let darkPrimary = Color(red: 0.09, green: 0.09, blue: 0.11)     // Near black
    static let darkSurface = Color(red: 0.15, green: 0.15, blue: 0.16)     // Dark gray
    static let darkAccent = Color(red: 0.98, green: 0.75, blue: 0.14)      // Gold accent
    static let darkText = Color(red: 0.98, green: 0.98, blue: 0.98)        // Off white
}
```

### Vibrant & Playful

```swift
extension Color {
    static let vibrantPrimary = Color(red: 0.49, green: 0.23, blue: 0.93)  // Purple
    static let vibrantSecondary = Color(red: 0.93, green: 0.28, blue: 0.60) // Pink
    static let vibrantAccent = Color(red: 0.06, green: 0.73, blue: 0.51)   // Green
    static let vibrantBackground = Color(red: 0.98, green: 0.96, blue: 1.0) // Lavender
}
```

## Spacing System

```swift
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
    static let section: CGFloat = 64
}
```

## Corner Radius System

```swift
enum Radius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let full: CGFloat = 9999
}
```

## Common View Modifiers

```swift
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.background)
                    .shadow(color: .black.opacity(0.08), radius: 20, y: 10)
            )
    }
}

struct GlassStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
    }
}

struct OutlineStyle: ViewModifier {
    var color: Color = .secondary.opacity(0.2)

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(color, lineWidth: 1)
            )
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
    func glassStyle() -> some View { modifier(GlassStyle()) }
    func outlineStyle(color: Color = .secondary.opacity(0.2)) -> some View {
        modifier(OutlineStyle(color: color))
    }
}
```

## ScrollOffset Preference Key

```swift
struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// Usage
ScrollView {
    content
        .background(
            GeometryReader { geo in
                Color.clear.preference(
                    key: ScrollOffsetKey.self,
                    value: geo.frame(in: .named("scroll")).minY
                )
            }
        )
}
.coordinateSpace(name: "scroll")
.onPreferenceChange(ScrollOffsetKey.self) { offset in
    // React to scroll position
}
```

## Preview Helpers

```swift
#Preview("Light Mode") {
    ContentView()
        .preferredColorScheme(.light)
}

#Preview("Dark Mode") {
    ContentView()
        .preferredColorScheme(.dark)
}

#Preview("Large Text") {
    ContentView()
        .environment(\.sizeCategory, .accessibilityLarge)
}

#Preview("Small Device") {
    ContentView()
        .previewDevice("iPhone SE (3rd generation)")
}

#Preview("Landscape") {
    ContentView()
        .previewInterfaceOrientation(.landscapeLeft)
}
```

## Clamping Extension

```swift
extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// Usage
let progress = scrollOffset.clamped(to: 0...1)
```

## Conditional Modifier

```swift
extension View {
    @ViewBuilder
    func `if`<Transform: View>(_ condition: Bool, transform: (Self) -> Transform) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

// Usage
Text("Hello")
    .if(isHighlighted) { view in
        view.foregroundStyle(.accent)
    }
```
