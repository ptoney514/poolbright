# PoolBright iOS Engineering Review

**Scope**: SwiftUI architecture, state management, concurrency, navigation, and simplification opportunities across the core app shell and major feature screens.

**Target**: iOS 26.0 / Xcode 26 / Swift 6

---

## 1. Singleton-Heavy Architecture vs. Environment Injection

The app uses `AuthManager.shared`, `EntitlementManager.shared`, `SyncManager.shared`, `NetworkMonitor.shared`, `WeatherAutomationManager.shared`, `ObservabilityService.shared`, and `HapticManager` as static singletons. Views reach for these directly inside `body`, `onAppear`, and `onChange` closures.

**Problems this creates:**

- **Invisible dependencies.** Views like `HomeView` and `MyPoolsView` reference `AuthManager.shared.isAuthenticated` and `AuthManager.shared.isGuestMode` inside computed properties and `onChange` handlers, but these dependencies are invisible to the SwiftUI dependency graph. Since `AuthManager` is `@Observable`, reading its properties inside `body` does trigger observation -- but only when the read happens inline in a view's body computation, not inside closures passed to `Task {}` or `onAppear`.

- **Testing is blocked.** Every view is hardwired to the production singleton. There is no way to inject a mock `AuthManager` or `EntitlementManager` into a preview or test without modifying global state.

- **Duplicated wiring.** `@State private var entitlementManager = EntitlementManager.shared` appears in `MainTabView.swift:20`, `HomeView.swift:15`, `TestChatView.swift:14`, and `MyPoolsView.swift:23`. This pattern creates a local `@State` wrapper around a global singleton, which is semantically confusing -- `@State` implies ownership, but the singleton is shared.

**Recommendation:** Inject `AuthManager`, `EntitlementManager`, and `SyncManager` through `.environment()` at the app root (in `PoolBrightApp.swift`), the same way `AppState` is already injected. Views then use `@Environment(AuthManager.self)`. This eliminates the duplicate `@State` wrappers, makes previews trivial, and opens the door to test injection.

**Files**: `PoolBrightApp.swift`, `ContentView.swift`, `MainTabView.swift`, `HomeView.swift`, `TestChatView.swift`, `MyPoolsView.swift`

---

## 2. Duplicated Weather Refresh Logic

The weather fetch-and-geocode-if-needed pattern is copy-pasted across three views:

- `HomeView.swift` (lines 431-490, `refreshWeather(for:)`)
- `InsightsView.swift` (lines 602-659, `refreshWeather(for:)`)
- `MyPoolsView.swift` (has its own weather automation refresh)

Each copy includes the same geocoding fallback, pool ID guard, weather fetch, and alert evaluation. The `weatherSymbol(for:)` helper is also duplicated between `HomeView.swift:508` and `InsightsView.swift:661`.

**Recommendation:** Extract weather orchestration into a single `WeatherStateManager` (or add it to the existing `WeatherService`) that owns the fetch-geocode-evaluate lifecycle. Views observe the result, not the process. This eliminates approximately 120 lines of duplicated async logic.

---

## 3. Duplicated Mission Query Logic

The fetch-active-SLAM-mission pattern appears in both `TestChatViewModel.swift` (lines 364-397, `refreshMissionState()`) and `InsightsView.swift` (lines 674-711, `refreshMissionSnapshot()`). Both build identical `FetchDescriptor` predicates, fetch events, and filter by mission ID.

Similarly, the `missionEventIcon(_:)` helper that maps `MissionEventKind` to SF Symbols is duplicated in `TestChatView.swift:464` and `InsightsView.swift:713`.

**Recommendation:** Extract a `MissionRepository` or shared query helper that returns the active mission and its recent events. Both features call it instead of duplicating the SwiftData query construction.

---

## 4. View Body Complexity

Several views have `body` properties that are excessively long, making it difficult to reason about what triggers a redraw:

- **`MainTabView.swift`**: The file is 778 lines. The `body` property runs from line 23 to line 172. It inlines the entire `TabView`, all four tab content blocks, the custom tab bar, keyboard observation, and multiple `.sheet`/`.alert` modifiers. Six private sheet/alert views are also defined in this file.

- **`HomeView.swift`**: The file is 891 lines. The main `body` is around 100 lines, but the file contains numerous large computed view properties (`gradientHeader`, `poolStatusCard`, `guestAccessCard`, `weatherReadinessCard`, `chemistryMiniCards`, `aiInsightCard`, `actionsSection`, `recentActivitySection`, `emptyStateSection`), plus weather logic, utility functions, and helper types all in one file.

- **`MyPoolsView.swift`**: Over 700 lines with inline sheet views, profile navigation, account deletion flows, sync status display, and weather automation UI all in one file.

**Recommendation:** Break `MainTabView.swift` apart: move `QuickActionsSheet`, `QuickLogChemicalSheet`, `QuickAddNoteSheet`, and `ModernTabBar` into their own files. They are already `private struct` types and only need `internal` access. This alone reduces `MainTabView.swift` from 778 lines to around 200.

---

## 5. Keyboard Handling is UIKit-Based and Duplicated

Both `MainTabView.swift` (lines 151-156, 210-224) and `TestChatView.swift` (lines 92-100, 217-231) use `NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)` with an identical `keyboardHeight(from:)` helper to track keyboard height.

On iOS 26, SwiftUI provides `.safeAreaInset` and `.scrollDismissesKeyboard(.interactively)` which handle most keyboard avoidance natively. `TestChatView` already uses `.scrollDismissesKeyboard(.interactively)` but still manually tracks keyboard height.

**Recommendation:** Consolidate keyboard tracking into a single `KeyboardObserver` if manual height is truly needed (e.g., for the tab bar hide logic), or remove it if the built-in safe area handling suffices. The duplicated `keyboardHeight(from:)` should exist in one place.

---

## 6. AppState UserDefaults Coupling

`AppState.swift` (lines 48-69) uses manual `access(keyPath:)` / `withMutation(keyPath:)` calls to bridge `UserDefaults` reads into the `@Observable` system. This is a correct but fragile pattern -- if a developer adds a new persisted property and forgets the `access`/`withMutation` wrapper, the UI will silently fail to update.

Additionally, `ThemeVariant.current` is a static computed property backed by `UserDefaults` (in `Theme.swift:26-39`). It is synchronized with `AppState.themeVariant` via `onChange` in `PoolBrightApp.swift:30-31`, creating two sources of truth for the active theme variant.

**Recommendation:** Use `@AppStorage` for simple persisted flags (`hasCompletedOnboarding`, `hasAuthenticated`), which automatically integrates with `@Observable` on iOS 17+. For `ThemeVariant`, make it a single property on `AppState` and eliminate the static `ThemeVariant.current` to remove the dual-source-of-truth problem. All callers currently reading `ThemeVariant.current` would instead read from the environment.

---

## 7. Theme System Static Property Overhead

`Theme.Colors` (Theme.swift lines 187-275) exposes every color as a `static var` that calls `palette()` on each access. `palette()` switches on `ThemeVariant.current` (a `UserDefaults` read) and constructs a full `Palette` struct on every call. During a scroll or animation, this means dozens of `UserDefaults` reads and `Palette` allocations per frame.

The `glassCard()` view modifier (Theme.swift:409-439) switches on `ThemeVariant.current` at the call site rather than using the `colorScheme` environment, meaning it does not respond to dark/light mode correctly in all cases (e.g., `variantB` case uses `Theme.Colors.card` without checking `colorScheme`).

**Recommendation:** Cache the resolved `Palette` once when the variant changes (e.g., store it on `AppState` or as a `@State` at the root). This eliminates the per-frame `UserDefaults` reads. For `glassCard()`, pass `colorScheme` as a parameter (consistent with `adaptiveCardStyle(_:)`).

---

## 8. TestChatViewModel Owns ModelContext

`TestChatViewModel` (line 33) takes a `ModelContext` as an init parameter and stores it. This is unusual in SwiftUI -- `ModelContext` is typically provided by the environment and used at the view layer. Holding a reference to it in a view model can cause issues if the context is invalidated or if the view model outlives the view hierarchy that provided the context.

The view model also performs `modelContext.insert()`, `modelContext.save()`, and `modelContext.fetch()` directly, mixing data-layer concerns with presentation logic.

**Recommendation:** Either pass `modelContext` into individual methods rather than storing it, or extract the SwiftData operations into a repository/service that the view model calls. This also makes the view model testable without a live SwiftData stack.

---

## 9. Task Lifecycle Management

Several views spawn `Task {}` blocks in `onAppear` and `onChange` without cancellation:

- `ContentView.swift:78-84` spawns a Task in `onAppear` for sync and cloud hydration
- `ContentView.swift:58-60` spawns a Task in `onChange(of: networkMonitor.isConnected)` for sync
- `HomeView.swift:453` and `479` spawn Tasks in `refreshWeather(for:)` without storing handles
- `InsightsView.swift:623` and `648` do the same

If the user rapidly switches tabs or the pool changes quickly, stale Tasks continue running and may apply results to the wrong pool (mitigated by the `poolID` guard, which is good, but the Tasks still run unnecessarily).

**Recommendation:** Store Task handles in `@State` or on the view model and cancel them in `onDisappear` or when the triggering value changes. SwiftUI's `.task(id:)` modifier handles this automatically -- prefer it over manual `Task {}` + `onAppear`.

---

## 10. Navigation Architecture

The app uses a mix of navigation patterns:

- `MainTabView` owns a `@State private var homePath = NavigationPath()` and passes it as a `$Binding` to `HomeView` for programmatic navigation
- Other tabs (`test`, `insights`, `myPools`) each wrap content in their own `NavigationStack` without a shared path
- `TestChatViewModel` is constructed inline in the `TabView` body (MainTabView.swift:52), meaning a new instance is created every time the view re-evaluates

The inline construction at `MainTabView.swift:52` is the most significant issue: `TestChatView(vm: TestChatViewModel(pool: pool, modelContext: modelContext))` creates a new view model (and resets the chat state) whenever `MainTabView.body` is re-evaluated, which can happen on any `appState` change.

**Recommendation:** Hoist the `TestChatViewModel` into a `@State` property on `MainTabView` (or manage it through `AppState`) so it survives re-evaluations. Use `.task(id: appState.currentPool?.id)` to reset it only when the active pool actually changes.

---

## 11. Legacy Alert API

`MainTabView.swift:144-150` uses the deprecated `Alert` struct:
```swift
.alert(item: $quickActionAlert) { alert in
    Alert(
        title: Text(alert.title),
        message: Text(alert.message),
        dismissButton: .default(Text("OK"))
    )
}
```

**Recommendation:** Migrate to the modern `.alert(_:isPresented:actions:message:)` modifier available since iOS 15.

---

## 12. UITabBar.appearance() Global Mutation

`MainTabView.swift:7-8` sets `UITabBar.appearance().isHidden = true` in the view's `init()`. This is a global mutation that affects all `UITabBar` instances in the process, persists after the view is destroyed, and executes on every view init (not just once).

**Recommendation:** Use `.toolbar(.hidden, for: .tabBar)` on each tab's content (which is already done on lines 47, 61, 75, 88, and 90-91). The `UITabBar.appearance()` call is redundant and should be removed.

---

## 13. Concurrency: Missing Task.sleep Error Handling

`ContentView.swift:40` uses `try? await Task.sleep(nanoseconds:)` which silently swallows `CancellationError`. While not harmful here (it is a splash screen delay), the `nanoseconds` API is deprecated in favor of `Task.sleep(for: .seconds(1.7))`.

`TestChatViewModel.swift:246` also uses `try await Task.sleep(for: .seconds(1.5))` inside `generate()` without a cancellation check, meaning the 1.5-second artificial delay cannot be interrupted if the user navigates away.

---

## Prioritized List of Most Impactful Changes

Listed by engineering impact (highest first):

1. **Fix TestChatViewModel recreation on every body evaluation** (MainTabView.swift:52). This is a correctness bug -- the chat state resets unexpectedly. Hoist the VM into `@State` and key it on pool ID.

2. **Replace singletons with environment injection** for `AuthManager`, `EntitlementManager`, `SyncManager`. Eliminates the `@State private var x = X.shared` anti-pattern across 6+ files, unblocks testability, and makes dependency flow explicit.

3. **Extract duplicated weather refresh logic** into a shared service. Removes approximately 120 lines of copy-pasted async code across `HomeView` and `InsightsView`, plus the duplicated `weatherSymbol(for:)` helper.

4. **Break up large view files.** Move `ModernTabBar`, `QuickActionsSheet`, `QuickLogChemicalSheet`, `QuickAddNoteSheet` out of `MainTabView.swift`. Similar decomposition for `HomeView.swift` and `MyPoolsView.swift`. Reduces cognitive load and improves build times.

5. **Cache the Theme Palette** to avoid per-frame `UserDefaults` reads and `Palette` construction. Eliminate the `ThemeVariant.current` static in favor of a single source of truth on `AppState`.

6. **Use `.task(id:)` instead of manual Task blocks** in `onAppear`/`onChange` throughout `ContentView`, `HomeView`, `InsightsView`, and `MyPoolsView`. This automatically handles cancellation on view disappearance or value change.

7. **Consolidate keyboard tracking** into one reusable component, or remove it in favor of SwiftUI's built-in safe area handling. Remove `UITabBar.appearance()` mutation.

8. **Extract mission query logic** into a shared repository. Removes duplicated `FetchDescriptor` construction and event filtering between `TestChatViewModel` and `InsightsView`.

9. **Decouple TestChatViewModel from ModelContext** -- pass context per-method or extract a repository layer so the VM is testable without a live SwiftData container.

10. **Migrate deprecated APIs** -- replace `Alert` struct usage with modern alert modifiers, replace `Task.sleep(nanoseconds:)` with `Task.sleep(for:)`.
