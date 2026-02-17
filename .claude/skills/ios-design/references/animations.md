# Animation Patterns (iOS 17+/18+)

## PhaseAnimator (iOS 17+)

Multi-step animations through discrete phases:

```swift
// Basic continuous animation
struct PulsingDot: View {
    var body: some View {
        Circle()
            .fill(.accent)
            .frame(width: 20, height: 20)
            .phaseAnimator([false, true]) { content, phase in
                content
                    .scaleEffect(phase ? 1.2 : 1.0)
                    .opacity(phase ? 0.7 : 1.0)
            } animation: { phase in
                .easeInOut(duration: 0.8)
            }
    }
}
```

### Enum-Based Multi-Phase Animation

```swift
struct BouncingIcon: View {
    enum AnimationPhase: CaseIterable {
        case initial, lift, drop, squash, settle

        var yOffset: CGFloat {
            switch self {
            case .initial: return 0
            case .lift: return -60
            case .drop: return 0
            case .squash: return 5
            case .settle: return 0
            }
        }

        var scale: CGSize {
            switch self {
            case .initial: return CGSize(width: 1, height: 1)
            case .lift: return CGSize(width: 0.9, height: 1.1)
            case .drop: return CGSize(width: 1, height: 1)
            case .squash: return CGSize(width: 1.2, height: 0.8)
            case .settle: return CGSize(width: 1, height: 1)
            }
        }
    }

    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 60))
            .foregroundStyle(.pink)
            .phaseAnimator(AnimationPhase.allCases) { content, phase in
                content
                    .offset(y: phase.yOffset)
                    .scaleEffect(phase.scale)
            } animation: { phase in
                switch phase {
                case .initial: .spring(response: 0.2, dampingFraction: 0.8)
                case .lift: .easeOut(duration: 0.3)
                case .drop: .easeIn(duration: 0.2)
                case .squash: .spring(response: 0.15, dampingFraction: 0.4)
                case .settle: .spring(response: 0.3, dampingFraction: 0.7)
                }
            }
    }
}
```

### Trigger-Based PhaseAnimator

```swift
struct SuccessCheckmark: View {
    @State private var trigger = false

    enum Phase: CaseIterable {
        case waiting, drawing, complete
    }

    var body: some View {
        VStack {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.green)
                .phaseAnimator(Phase.allCases, trigger: trigger) { content, phase in
                    content
                        .scaleEffect(phase == .drawing ? 1.3 : 1.0)
                        .rotationEffect(.degrees(phase == .complete ? 360 : 0))
                        .opacity(phase == .waiting ? 0.5 : 1.0)
                } animation: { phase in
                    switch phase {
                    case .waiting: .spring(response: 0.3)
                    case .drawing: .spring(response: 0.4, dampingFraction: 0.5)
                    case .complete: .spring(response: 0.6, dampingFraction: 0.8)
                    }
                }

            Button("Trigger") {
                trigger.toggle()
            }
            .padding(.top, 20)
        }
    }
}
```

## KeyframeAnimator (iOS 17+)

Timeline-based animations with different curves per property:

```swift
struct KeyframeAnimationValues {
    var scale: Double = 1.0
    var verticalStretch: Double = 1.0
    var translation: CGSize = .zero
    var rotation: Angle = .zero
    var opacity: Double = 1.0
}

struct BouncyEmoji: View {
    @State private var trigger = false

    var body: some View {
        VStack {
            Text("🎉")
                .font(.system(size: 100))
                .keyframeAnimator(
                    initialValue: KeyframeAnimationValues(),
                    trigger: trigger
                ) { content, value in
                    content
                        .scaleEffect(value.scale)
                        .scaleEffect(y: value.verticalStretch)
                        .offset(value.translation)
                        .rotationEffect(value.rotation)
                        .opacity(value.opacity)
                } keyframes: { _ in
                    KeyframeTrack(\.scale) {
                        SpringKeyframe(0.8, duration: 0.2, spring: .snappy)
                        SpringKeyframe(1.2, duration: 0.3, spring: .bouncy)
                        SpringKeyframe(1.0, duration: 0.2, spring: .smooth)
                    }

                    KeyframeTrack(\.verticalStretch) {
                        LinearKeyframe(1.0, duration: 0.1)
                        SpringKeyframe(1.3, duration: 0.2)
                        SpringKeyframe(0.8, duration: 0.1)
                        SpringKeyframe(1.0, duration: 0.2)
                    }

                    KeyframeTrack(\.translation) {
                        SpringKeyframe(CGSize(width: 0, height: -50), duration: 0.3)
                        SpringKeyframe(.zero, duration: 0.3)
                    }

                    KeyframeTrack(\.rotation) {
                        LinearKeyframe(.zero, duration: 0.1)
                        CubicKeyframe(.degrees(-15), duration: 0.15)
                        CubicKeyframe(.degrees(15), duration: 0.2)
                        CubicKeyframe(.zero, duration: 0.15)
                    }
                }

            Button("Celebrate!") {
                trigger.toggle()
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
```

### Keyframe Types

```swift
// LinearKeyframe: Constant velocity between points
KeyframeTrack(\.opacity) {
    LinearKeyframe(1.0, duration: 0.5)
    LinearKeyframe(0.0, duration: 0.5)
}

// SpringKeyframe: Spring physics
KeyframeTrack(\.scale) {
    SpringKeyframe(1.5, duration: 0.3, spring: .bouncy)
    SpringKeyframe(1.0, duration: 0.2, spring: .smooth)
}

// CubicKeyframe: Bezier curve with optional tangents
KeyframeTrack(\.translation.width) {
    CubicKeyframe(100, duration: 0.5)
    CubicKeyframe(0, duration: 0.5)
}

// MoveKeyframe: Instant jump (no animation)
KeyframeTrack(\.opacity) {
    MoveKeyframe(0.0) // Instantly set to 0
    LinearKeyframe(1.0, duration: 0.5)
}
```

## Spring Presets

```swift
extension Animation {
    // Quick, responsive interactions
    static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.7)

    // Smooth, gentle movements
    static let smooth = Animation.spring(response: 0.5, dampingFraction: 0.85)

    // Playful, bouncy effects
    static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.5)

    // Dramatic, attention-grabbing
    static let dramatic = Animation.spring(response: 0.8, dampingFraction: 0.6)

    // iOS 17+ built-in presets
    // .spring(.bouncy)
    // .spring(.snappy)
    // .spring(.smooth)
}
```

## Staggered Animations

```swift
struct StaggeredListView: View {
    let items: [Item]
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                ItemRow(item: item)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(
                        .spring(response: 0.5, dampingFraction: 0.8)
                        .delay(Double(index) * 0.05),
                        value: appeared
                    )
            }
        }
        .onAppear {
            appeared = true
        }
    }
}
```

## Symbol Effect Animations (iOS 17+)

```swift
struct SymbolEffectExamples: View {
    @State private var isFavorite = false
    @State private var bounceValue = 0

    var body: some View {
        VStack(spacing: 30) {
            // Bounce effect
            Image(systemName: "bell.fill")
                .font(.largeTitle)
                .symbolEffect(.bounce, value: bounceValue)

            // Pulse effect
            Image(systemName: "heart.fill")
                .font(.largeTitle)
                .foregroundStyle(.pink)
                .symbolEffect(.pulse, options: .repeating)

            // Replace effect (icon swap)
            Button {
                isFavorite.toggle()
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.largeTitle)
                    .foregroundStyle(isFavorite ? .pink : .gray)
                    .contentTransition(.symbolEffect(.replace))
            }

            // Scale effect
            Image(systemName: "star.fill")
                .font(.largeTitle)
                .foregroundStyle(.yellow)
                .symbolEffect(.scale.up, isActive: true)

            // Variable color (animated)
            Image(systemName: "wifi")
                .font(.largeTitle)
                .symbolEffect(.variableColor.iterative.reversing)

            Button("Bounce") {
                bounceValue += 1
            }
        }
    }
}
```

## Matched Geometry Effect

```swift
struct HeroTransitionView: View {
    @Namespace private var animation
    @State private var isExpanded = false
    @State private var selectedItem: Item?

    var body: some View {
        ZStack {
            // Grid of cards
            if !isExpanded {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 16) {
                    ForEach(items) { item in
                        CardView(item: item)
                            .matchedGeometryEffect(id: item.id, in: animation)
                            .onTapGesture {
                                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                    selectedItem = item
                                    isExpanded = true
                                }
                            }
                    }
                }
            }

            // Expanded view
            if isExpanded, let item = selectedItem {
                ExpandedCardView(item: item)
                    .matchedGeometryEffect(id: item.id, in: animation)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                            isExpanded = false
                            selectedItem = nil
                        }
                    }
                    .transition(.opacity)
            }
        }
    }
}
```

## Scroll-Driven Animations

```swift
struct ParallaxScrollView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(items) { item in
                    GeometryReader { geo in
                        let minY = geo.frame(in: .global).minY
                        let screenHeight = UIScreen.main.bounds.height
                        let progress = minY / screenHeight

                        ItemCard(item: item)
                            .scaleEffect(1 + (progress * 0.1).clamped(to: 0...0.1))
                            .opacity(1 - (progress * -0.5).clamped(to: 0...0.3))
                            .rotation3DEffect(
                                .degrees(progress * 10),
                                axis: (x: 1, y: 0, z: 0),
                                perspective: 0.5
                            )
                    }
                    .frame(height: 300)
                }
            }
        }
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
```

## Custom Transitions

```swift
extension AnyTransition {
    static var slideAndFade: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    static var scaleAndBlur: AnyTransition {
        .modifier(
            active: ScaleBlurModifier(scale: 0.8, blur: 10, opacity: 0),
            identity: ScaleBlurModifier(scale: 1, blur: 0, opacity: 1)
        )
    }

    static func flyIn(from edge: Edge) -> AnyTransition {
        .asymmetric(
            insertion: .move(edge: edge)
                .combined(with: .scale(scale: 0.9))
                .combined(with: .opacity),
            removal: .opacity
        )
    }
}

struct ScaleBlurModifier: ViewModifier {
    let scale: CGFloat
    let blur: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .blur(radius: blur)
            .opacity(opacity)
    }
}

// Usage
struct TransitionExample: View {
    @State private var showDetail = false

    var body: some View {
        ZStack {
            if showDetail {
                DetailView()
                    .transition(.scaleAndBlur)
            }
        }
        .animation(.spring(response: 0.4), value: showDetail)
    }
}
```

## Loading Animations

```swift
struct DotsLoader: View {
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(.accent)
                    .frame(width: 10, height: 10)
                    .phaseAnimator([0, 1, 2]) { content, phase in
                        content
                            .offset(y: phase == index ? -10 : 0)
                            .opacity(phase == index ? 1 : 0.5)
                    } animation: { _ in
                        .spring(response: 0.3, dampingFraction: 0.5)
                    }
            }
        }
    }
}

struct SpinnerLoader: View {
    @State private var isAnimating = false

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.7)
            .stroke(.accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
            .frame(width: 40, height: 40)
            .rotationEffect(.degrees(isAnimating ? 360 : 0))
            .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isAnimating)
            .onAppear { isAnimating = true }
    }
}

struct SkeletonView: View {
    @State private var shimmerOffset: CGFloat = -200

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.secondary.opacity(0.2))
            .overlay(
                LinearGradient(
                    colors: [.clear, .white.opacity(0.3), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: shimmerOffset)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    shimmerOffset = 400
                }
            }
    }
}
```

## Haptic Feedback Integration

```swift
enum Haptic {
    case light, medium, heavy, soft, rigid
    case success, warning, error
    case selection

    func fire() {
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

// Usage in animations
Button("Save") {
    Haptic.success.fire()
    withAnimation(.spring(response: 0.3)) {
        isSaved = true
    }
}
```
