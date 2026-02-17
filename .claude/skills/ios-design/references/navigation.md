# Navigation Patterns (iOS 17+/18+)

## NavigationStack Fundamentals

NavigationStack replaced NavigationView starting iOS 16. Use NavigationStack for single-column navigation and NavigationSplitView for multi-column.

### Basic NavigationStack

```swift
struct ContentView: View {
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            List {
                NavigationLink("Go to Detail", value: "detail")
                NavigationLink("Go to Settings", value: Route.settings)
            }
            .navigationTitle("Home")
            .navigationDestination(for: String.self) { value in
                DetailView(id: value)
            }
            .navigationDestination(for: Route.self) { route in
                route.destination
            }
        }
    }
}
```

## Type-Safe Route Enum Pattern

```swift
enum Route: Hashable {
    case home
    case detail(id: String)
    case profile(user: User)
    case settings

    @ViewBuilder
    var destination: some View {
        switch self {
        case .home:
            HomeView()
        case .detail(let id):
            DetailView(id: id)
        case .profile(let user):
            ProfileView(user: user)
        case .settings:
            SettingsView()
        }
    }
}

// Usage
struct AppView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    route.destination
                }
        }
        .environment(\.navigate, { route in
            path.append(route)
        })
    }
}
```

## Centralized Router Pattern

```swift
@Observable
final class Router {
    var path = NavigationPath()

    func navigate(to route: Route) {
        path.append(route)
    }

    func navigateBack() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func navigateToRoot() {
        path.removeLast(path.count)
    }

    func replace(with routes: [Route]) {
        path = NavigationPath()
        for route in routes {
            path.append(route)
        }
    }
}

// Usage with Environment
struct ContentView: View {
    @State private var router = Router()

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: Route.self) { $0.destination }
        }
        .environment(router)
    }
}

struct SomeChildView: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button("Go to Profile") {
            router.navigate(to: .profile(user: currentUser))
        }
    }
}
```

## TabView with Per-Tab Navigation (iOS 18)

```swift
struct MainTabView: View {
    @State private var selectedTab = 0
    @State private var homePath: [Route] = []
    @State private var searchPath: [Route] = []
    @State private var profilePath: [Route] = []

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house", value: 0) {
                NavigationStack(path: $homePath) {
                    HomeView()
                        .navigationDestination(for: Route.self) { $0.destination }
                }
            }

            Tab("Search", systemImage: "magnifyingglass", value: 1) {
                NavigationStack(path: $searchPath) {
                    SearchView()
                        .navigationDestination(for: Route.self) { $0.destination }
                }
            }

            Tab("Profile", systemImage: "person", value: 2) {
                NavigationStack(path: $profilePath) {
                    ProfileView()
                        .navigationDestination(for: Route.self) { $0.destination }
                }
            }
        }
    }
}
```

## iOS 18 Tab Struct Syntax

```swift
struct ModernTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            .badge(3) // Show badge

            Tab("Search", systemImage: "magnifyingglass") {
                SearchView()
            }

            Tab("Favorites", systemImage: "heart") {
                FavoritesView()
            }
            .customizationID("Tab.favorites") // Enable customization

            Tab("Profile", systemImage: "person.crop.circle") {
                ProfileView()
            }
        }
        .tabViewStyle(.sidebarAdaptable) // Sidebar on iPad
    }
}
```

## Tab Customization (iOS 18)

```swift
struct CustomizableTabView: View {
    @AppStorage("tabCustomization") var customization: TabViewCustomization

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            .customizationID("home")
            .customizationBehavior(.disabled, for: .sidebar, .tabBar) // Prevent moving

            TabSection("Content") {
                Tab("Feed", systemImage: "newspaper") {
                    FeedView()
                }
                .customizationID("feed")

                Tab("Explore", systemImage: "safari") {
                    ExploreView()
                }
                .customizationID("explore")
            }
            .customizationID("content-section")
        }
        .tabViewCustomization($customization)
    }
}
```

## Deep Linking Support

```swift
enum DeepLink {
    case home
    case detail(id: String)
    case profile(userId: String)

    init?(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
              let host = components.host else { return nil }

        switch host {
        case "home":
            self = .home
        case "detail":
            if let id = components.queryItems?.first(where: { $0.name == "id" })?.value {
                self = .detail(id: id)
            } else { return nil }
        case "profile":
            if let userId = components.queryItems?.first(where: { $0.name == "userId" })?.value {
                self = .profile(userId: userId)
            } else { return nil }
        default:
            return nil
        }
    }

    func toRoutes() -> [Route] {
        switch self {
        case .home:
            return []
        case .detail(let id):
            return [.detail(id: id)]
        case .profile(let userId):
            return [.profile(user: User(id: userId))]
        }
    }
}

// App integration
@main
struct MyApp: App {
    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(router)
                .onOpenURL { url in
                    if let deepLink = DeepLink(url: url) {
                        router.replace(with: deepLink.toRoutes())
                    }
                }
        }
    }
}
```

## Sheet & Modal Presentation

```swift
struct ModalPresentation: View {
    @State private var showSheet = false
    @State private var showFullScreen = false
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        VStack(spacing: 20) {
            Button("Show Sheet") { showSheet = true }
            Button("Show Full Screen") { showFullScreen = true }
        }
        .sheet(isPresented: $showSheet) {
            SheetContent()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(20)
                .presentationBackground(.ultraThinMaterial)
                .presentationContentInteraction(.scrolls) // Allow scrolling before expanding
        }
        .fullScreenCover(isPresented: $showFullScreen) {
            FullScreenContent()
                .presentationBackground(.black)
        }
    }
}
```

## Custom Sheet Heights

```swift
struct CustomSheetView: View {
    @State private var showSheet = false

    var body: some View {
        Button("Show") { showSheet = true }
            .sheet(isPresented: $showSheet) {
                SheetContent()
                    .presentationDetents([
                        .height(200),           // Fixed height
                        .fraction(0.5),         // 50% of screen
                        .medium,                // System medium
                        .large,                 // System large
                        .custom(CustomDetent.self) // Custom calculation
                    ])
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium)) // Interact with content behind
                    .interactiveDismissDisabled() // Prevent swipe dismiss
            }
    }
}

struct CustomDetent: CustomPresentationDetent {
    static func height(in context: Context) -> CGFloat? {
        // Dynamic height based on context
        return context.maxDetentValue * 0.7
    }
}
```

## Navigation Title Card (iOS 18 Pattern)

```swift
struct NavigationTitleCardView: View {
    @State private var inlineTitleOpacity: Double = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Hero Card
                    NavigationTitleCard(
                        icon: "star.fill",
                        title: "Feed",
                        description: "Your personalized content stream"
                    )
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(
                                key: ScrollOffsetKey.self,
                                value: geo.frame(in: .named("scroll")).minY
                            )
                        }
                    )

                    // Content
                    LazyVStack {
                        ForEach(items) { item in
                            ItemRow(item: item)
                        }
                    }
                }
            }
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(ScrollOffsetKey.self) { offset in
                withAnimation(.easeInOut(duration: 0.2)) {
                    inlineTitleOpacity = offset < -100 ? 1 : 0
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Feed")
                        .font(.body.bold())
                        .opacity(inlineTitleOpacity)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct NavigationTitleCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 48, weight: .medium))
                .foregroundStyle(.accent)

            Text(title)
                .font(.system(.title, design: .rounded, weight: .bold))

            Text(description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 20)
    }
}
```
