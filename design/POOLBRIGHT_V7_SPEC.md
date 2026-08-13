# PoolBright v7 — App Redesign Specification

You are a senior product manager and staff iOS architect working together.

**Goal:** Redesign the PoolBright iOS pool management app with an intelligent, weather-aware testing flow, responsive chemical feedback, and detailed analytics views — then implement using Claude Opus 4.6 Agent Teams in Xcode.

## App Concept

PoolBright is an existing iOS SwiftUI pool chemistry management app. The current version has basic chemical tracking and WeatherKit integration. This v7 redesign transforms the home screen into an intelligent testing co-pilot and adds rich chemical detail pages.

**Core experience:** When a pool owner opens the app, they're usually standing at the pool about to test. The app should guide that workflow — not just store data.

### What's changing in v7

- **Home screen redesign**: Replace flat card list with a readiness gauge, weather context strip, 2×2 chemical input grid with per-card personalities, and a contextual intelligence panel
- **Responsive feedback engine**: As users enter readings, the app cross-references chemicals against each other and current weather conditions to provide contextual dosing advice
- **Chemical detail views**: Tappable cards slide right to dedicated analytics pages with trend charts, dosing calculators, product pickers, treatment logging, and reading history
- **Proactive intelligence**: The app surfaces smart suggestions mid-testing (e.g., "your chlorine is low — test CYA to check if UV is the root cause")
- **Treatment logging**: Users can log chemical additions with product, amount, and timestamp — creating a cause-and-effect history alongside readings

### What's NOT changing in v7

- Backend/API layer (stays local-first with existing persistence)
- Pool configuration/settings screens
- Account/auth system
- Notification system (future iteration)

## Reference Design Artifacts

The following HTML prototypes should be placed in `/design/` and used as the source of truth for layout, spacing, color, typography, interaction patterns, and data flow:

- `pool-v4.html` — Home screen grid layout foundation (fixed 2×2 cards, intel panel pattern)
- `pool-v7.html` — Full app with detail views, dosing calculator, treatment logging, and analytics

---

## UX and Screen Map

### Screen 1: Home (Testing Co-Pilot)

**Purpose:** Primary screen. Entry point for testing flow and at-a-glance pool status.

**Key elements (top to bottom):**

1. **Header** — Pool name, volume, chlorine type, settings gear
2. **Weather context strip** — Horizontally scrollable chips showing pool-relevant weather: UV index, temperature forecast (next 3 days), rain (last 7 days), wind speed. Data from WeatherKit.
3. **Readiness gauge** — Left: animated radial arc showing current score (builds as readings are entered, starts blank). Right: last score badge with date, weekly testing streak dots (filled/partial/empty), progress bar, tested count label.
4. **Chemical input grid** — Fixed 2×2 grid of cards, each with a distinct personality:
   - **Free Chlorine** (top-left): Primary input + secondary CC (Combined Chlorine) sub-input with divider
   - **pH** (top-right): Input + mini gradient range bar (red→amber→green→amber→red) with sliding marker dot
   - **Alkalinity** (bottom-left): Input + "Buffer" meter (fill bar showing buffer strength)
   - **CYA / Stabilizer** (bottom-right): Input + Shield icon that activates ("UV shield active" in green) or warns ("UV exposed" in amber)
   - All cards: status dot (rounded square, colored by state), chevron `›` for detail navigation, value input, target range text, subtle glow on status change
5. **Intelligence panel** — Below the grid. Starts with empty state ("Enter a reading — I'll analyze with today's conditions"). As readings are entered, contextual feedback cards appear per-chemical with:
   - Chemical name badge (colored by status)
   - Status text (✓ In range / ⚠ Attention / ✕ Critical)
   - Weather-tagged explanation (UV, temp, rain, cross-reference tags)
   - Dosing recommendations when applicable
6. **Proactive suggestion card** — Appears after 2+ readings. Context-dependent: if FC is low and CYA not tested, suggests CYA. If pH is off and Alk not tested, suggests Alk. Purple-tinted card with dismiss option.

**Key interactions:**
- Typing into a card input triggers evaluation after 350ms debounce
- Each evaluation cross-references all other entered readings (e.g., pH feedback changes based on FC value)
- Readiness gauge animates smoothly as score changes
- Gauge shows ghost arc of last score (82%) as benchmark
- Water shimmer animation activates on gauge when score ≥ 75
- Tapping card area (outside input) navigates to detail view with slide-right transition

### Screen 2: Chemical Detail (Analytics + Action)

**Purpose:** Deep dive into a single chemical — see trends, get dosing recommendations, log treatments.

**Navigation:** Slide-right from home grid card. Back button "‹ Mi Casa Pool" slides left to return.

**Key elements (top to bottom):**

1. **Hero section** — Chemical name (uppercase label), large current value (color-coded), status badge with dot, target range
2. **Recommendation card** (appears when action needed or no reading):
   - Weather-contextual "why" explanation referencing UV, temp, cross-chemical relationships
   - **Adjustable target** — +/− buttons within safe range, dosing recalculates live
   - **Product picker** — Selectable buttons for different products (e.g., FC: Liquid Chlorine / Cal-Hypo Shock / Dichlor Granules; pH: Soda Ash / Borax / Muriatic Acid). Selection recalculates dosing.
   - **Dosing result** — Large amount display, unit, alternative measurement (oz → cups), pool-size note, weather-aware application tip
   - **"Log This Addition" button** — Records product, amount, timestamp. Turns green with checkmark on tap.
   - Smart guard: if wrong product selected (e.g., acid when pH needs raising), shows warning instead of dosing
3. **Status card** (appears when in range) — Confirmation text, no action needed message, cross-reference notes
4. **Trend section:**
   - Time filter tabs (Week / Month / 3 Mo / Year)
   - Canvas-drawn line chart with: target range band (green-shaded with dashed boundaries), data point dots (green in range, amber out), area fill gradient, y-axis labels, date x-axis
   - Stats row: Avg / High / Low across visible time range
5. **Treatment log** — Chronological list interleaving additions and readings:
   - Addition rows: 💧 icon, product name, amount, result ("→ 5.2 ppm 24h later")
   - Reading rows: 📊 icon, reading value, status note
6. **Reading history** — Each past reading with mini range bar visualization (target band + fill position)

**Products per chemical:**

| Chemical | Products | Notes |
|----------|----------|-------|
| Free Chlorine | Liquid Chlorine, Cal-Hypo Shock, Dichlor Granules | Dichlor note: also raises CYA |
| pH (raise) | Soda Ash, Borax (20 Mule) | Borax note: also raises borates |
| pH (lower) | Muriatic Acid | Warn if selected when pH needs raising |
| Alkalinity | Baking Soda | Minimal pH impact |
| CYA | Cyanuric Acid, Stabilizer Granules | Note: takes 48h to register |

### Screen 3: Existing Screens (Unchanged)

- Settings / Pool Configuration
- Any existing Insights or History views (may be enhanced later but not in this scope)

### Navigation Map

```
Home (Testing Co-Pilot)
  ├── [tap FC card] → Free Chlorine Detail → [‹ back] → Home
  ├── [tap pH card] → pH Detail → [‹ back] → Home
  ├── [tap Alk card] → Alkalinity Detail → [‹ back] → Home
  ├── [tap CYA card] → CYA Detail → [‹ back] → Home
  ├── [tap ⚙] → Settings (existing)
  └── Bottom nav: Home | Insights | + | History | Ask AI
```

---

## Technical Architecture

### Stack

- iOS 17+, Swift, SwiftUI, async/await
- WeatherKit for environmental data (existing integration)
- Local persistence via SwiftData (or existing Core Data stack — maintain current approach)
- Canvas/Charts framework for trend visualizations
- No new external dependencies

### Data Model

**Entities and relationships:**

```
Pool (existing — extend as needed)
  ├── name: String
  ├── volumeGallons: Int
  ├── chlorineType: ChlorineType (salt, liquid, tablet)
  └── chemicals: [ChemicalConfig]

ChemicalConfig
  ├── type: ChemicalType (enum: fc, cc, ph, alk, cya, calcium, borates)
  ├── targetLow: Double
  ├── targetHigh: Double
  ├── defaultTarget: Double
  └── isPrimary: Bool

Reading (existing — extend)
  ├── id: UUID
  ├── chemicalType: ChemicalType
  ├── value: Double
  ├── timestamp: Date
  ├── pool: Pool
  └── weatherSnapshot: WeatherSnapshot?

WeatherSnapshot (new)
  ├── uvIndex: Int
  ├── temperature: Double
  ├── waterTempEstimate: Double
  ├── rainLast7Days: Double
  ├── windSpeed: Double
  ├── capturedAt: Date

ChemicalAddition (new)
  ├── id: UUID
  ├── chemicalType: ChemicalType
  ├── product: Product
  ├── amount: Double
  ├── unit: String
  ├── timestamp: Date
  ├── pool: Pool
  ├── readingBefore: Reading? (optional link)
  └── readingAfter: Reading? (optional link)

Product
  ├── id: String
  ├── name: String
  ├── chemicalType: ChemicalType
  ├── direction: AdjustDirection (raise, lower)
  ├── factor: Double (dosing multiplier per unit of change per 10K gal)
  ├── unit: String
  ├── alternateUnit: String
  ├── alternateUnitDivisor: Double
  └── notes: String

TestingSession (new)
  ├── id: UUID
  ├── pool: Pool
  ├── startedAt: Date
  ├── completedAt: Date?
  ├── readings: [Reading]
  ├── additions: [ChemicalAddition]
  ├── readinessScore: Int?
  └── weatherSnapshot: WeatherSnapshot
```

**Enums:**

```swift
enum ChemicalType: String, CaseIterable, Codable {
    case fc, cc, ph, alk, cya, calcium, borates
}

enum AdjustDirection: String, Codable {
    case raise, lower
}

enum EvaluationLevel: String {
    case ok, warn, crit
}
```

### State Management

- `@Observable` classes for primary view models (iOS 17 Observation framework)
- `TestingSessionViewModel` — owns the active testing flow state, readings map, evaluation engine, score calculation, suggestion logic
- `ChemicalDetailViewModel` — owns detail view state, target adjustment, product selection, dose calculation, log action
- `WeatherService` — async provider for current conditions (existing, may need to expose UV/rain/wind)
- `ChemicalEvaluationEngine` — pure function module (no UI dependency) that takes a reading + all other readings + weather context and returns evaluation result with level, score contribution, and feedback HTML/text

### Chemical Evaluation Engine (Core Logic)

This is the brain of the app. It should be a standalone, testable module.

```swift
struct EvaluationResult {
    let level: EvaluationLevel    // ok, warn, crit
    let scoreContribution: Int     // points toward readiness score
    let feedback: String           // contextual explanation text
    let tags: [FeedbackTag]        // UV, temp, rain, cross-ref, stable, action
    let dosingAdvice: DosingAdvice? // nil if no action needed
}

struct EvaluationContext {
    let readings: [ChemicalType: Double]  // all current readings
    let weather: WeatherSnapshot
    let poolVolume: Int
}
```

**Key evaluation behaviors:**
- FC evaluation references UV index and temperature for burn rate context
- pH evaluation cross-references FC value (low pH + low FC = different advice than low pH alone)
- Alkalinity evaluation cross-references pH (explains pH stability or instability)
- CYA evaluation cross-references FC (low CYA may be root cause of low FC)
- All evaluations factor weather conditions into dosing amounts and retest timing
- Proactive suggestion logic: after 2+ readings, check what's NOT entered and whether entered values suggest testing it

### Dosing Calculator

Pure function that takes:
- Current value, target value, chemical type, selected product, pool volume
- Returns: amount, unit, alternative measurement, application notes, weather-aware tips
- Handles edge cases: wrong product direction, value already at/above target, out-of-range inputs

### Readiness Score

- Weighted by chemical importance: FC (35%), pH (30%), Alkalinity (20%), CYA (15%)
- Each chemical contributes 0 to its max weight based on evaluation
- Score is 0-100, recalculated on every reading change
- Ghost arc shows last session's score for comparison
- Animated gauge transitions using `withAnimation` or `Canvas` redraw

---

## File and Module Structure

```
PoolBright/
├── App/
│   ├── PoolBrightApp.swift (existing — update entry point if needed)
│   └── AppEnvironment.swift (existing — add new services)
│
├── Features/
│   ├── Home/
│   │   ├── HomeView.swift (main container — gauge, grid, intel)
│   │   ├── ReadinessGaugeView.swift (animated radial gauge with Canvas)
│   │   ├── WeatherStripView.swift (horizontal scrollable weather chips)
│   │   ├── ChemicalGridView.swift (2×2 grid container)
│   │   ├── ChemicalCardView.swift (base card with input + status dot + chevron)
│   │   ├── FCCardView.swift (FC-specific: CC sub-input)
│   │   ├── PHCardView.swift (pH-specific: gradient range bar + marker)
│   │   ├── AlkCardView.swift (Alkalinity-specific: buffer meter)
│   │   ├── CYACardView.swift (CYA-specific: shield icon)
│   │   ├── IntelPanelView.swift (feedback cards container)
│   │   ├── IntelCardView.swift (single feedback card with tags + dosing)
│   │   ├── SuggestionCardView.swift (proactive nudge card)
│   │   └── HomeViewModel.swift (testing session state, evaluations, score)
│   │
│   ├── ChemicalDetail/
│   │   ├── ChemicalDetailView.swift (main container — hero, rec, chart, history)
│   │   ├── DetailHeroView.swift (big value, status badge, range)
│   │   ├── RecommendationCardView.swift (why text, target adjuster, product picker, dosing)
│   │   ├── TargetAdjusterView.swift (+/− target with live recalc)
│   │   ├── ProductPickerView.swift (selectable product buttons)
│   │   ├── DosingResultView.swift (big amount, unit, alt, notes)
│   │   ├── LogAdditionButton.swift (log button with confirmation state)
│   │   ├── TrendChartView.swift (Canvas line chart with range bands)
│   │   ├── StatsRowView.swift (avg/high/low boxes)
│   │   ├── TreatmentLogView.swift (interleaved additions + readings)
│   │   ├── ReadingHistoryView.swift (past readings with mini range bars)
│   │   └── ChemicalDetailViewModel.swift (target, product, dose calc, log)
│   │
│   └── Settings/ (existing — no changes in v7)
│
├── Models/
│   ├── Pool.swift (existing — extend)
│   ├── Reading.swift (existing — extend with weather snapshot)
│   ├── ChemicalAddition.swift (new)
│   ├── Product.swift (new — product catalog)
│   ├── WeatherSnapshot.swift (new)
│   ├── TestingSession.swift (new)
│   ├── ChemicalType.swift (new enum)
│   └── EvaluationResult.swift (new)
│
├── Services/
│   ├── WeatherService.swift (existing — extend to expose UV, rain, wind)
│   ├── ChemicalEvaluationEngine.swift (new — core evaluation logic)
│   ├── DosingCalculator.swift (new — dosing math)
│   ├── ReadinessScoreCalculator.swift (new — weighted score logic)
│   └── ProductCatalog.swift (new — static product definitions)
│
├── Persistence/
│   ├── (existing persistence layer — extend for new entities)
│   ├── ChemicalAdditionStore.swift (new)
│   └── TestingSessionStore.swift (new)
│
├── DesignSystem/
│   ├── Colors.swift (existing — add new palette: --green, --amber, --red, --teal, --purple, --sky)
│   ├── Typography.swift (Outfit + JetBrains Mono font definitions)
│   ├── CardStyle.swift (reusable card modifiers with glow effects)
│   ├── TagView.swift (colored tag component: UV, temp, rain, stable, action, cross)
│   └── Animations.swift (gauge animation, shimmer effect, fadeUp)
│
├── design/
│   ├── pool-v4.html (reference prototype — home screen)
│   └── pool-v7.html (reference prototype — full app with detail views)
│
└── Tests/
    ├── ChemicalEvaluationEngineTests.swift
    ├── DosingCalculatorTests.swift
    ├── ReadinessScoreCalculatorTests.swift
    ├── CrossReferenceTests.swift (FC+pH, pH+Alk, CYA+FC interactions)
    └── HomeViewModelTests.swift
```

---

## Implementation Plan for Claude Agent Teams

### Task Breakdown

Below are the tasks organized for parallel execution. Tasks are sized for focused work sessions (30-90 min each). Dependencies are explicit — teammates can work in parallel on independent branches.

#### Phase 1: Foundation

- [ ] **T-001** — Define core enums and data types (`ChemicalType`, `EvaluationLevel`, `AdjustDirection`, `EvaluationResult`, `EvaluationContext`)
- [ ] **T-002** — Create `WeatherSnapshot` model and extend `WeatherService` to populate UV, water temp estimate, rain 7d, wind
- [ ] **T-003** — Create `Product` model and `ProductCatalog` (static definitions for all chemicals and their products with dosing factors)
- [ ] **T-004** — Create `ChemicalAddition` model and `TestingSession` model
- [ ] **T-005** — Design system: define color palette, typography (Outfit + JetBrains Mono), `TagView` component, `CardStyle` modifier with glow effect

#### Phase 2: Core Logic (no UI dependency)

- [ ] **T-006** — Implement `ChemicalEvaluationEngine` with all evaluation functions (FC, CC, pH, Alk, CYA) including weather context and cross-referencing
- [ ] **T-007** — Implement `DosingCalculator` — pure function taking current/target/product/pool volume, returning amount + alt measurement + notes
- [ ] **T-008** — Implement `ReadinessScoreCalculator` — weighted scoring (FC 35%, pH 30%, Alk 20%, CYA 15%) with animation-friendly output
- [ ] **T-009** — Write unit tests for evaluation engine: all chemical ranges, edge cases, cross-reference behaviors
- [ ] **T-010** — Write unit tests for dosing calculator: each product, wrong-direction guard, boundary values

#### Phase 3: Home Screen UI

- [ ] **T-011** — Build `ReadinessGaugeView` using Canvas — radial arc, ghost arc for last score, animated fill, water shimmer effect, score label
- [ ] **T-012** — Build `WeatherStripView` — horizontal scroll of weather chips with icons and values
- [ ] **T-013** — Build base `ChemicalCardView` — status dot, name, input field, target range, chevron, border/glow states
- [ ] **T-014** — Build specialized card views: `FCCardView` (with CC sub-input), `PHCardView` (gradient range bar + marker), `AlkCardView` (buffer meter), `CYACardView` (shield icon)
- [ ] **T-015** — Build `ChemicalGridView` — 2×2 LazyVGrid container assembling the four card views
- [ ] **T-016** — Build `IntelCardView` and `IntelPanelView` — feedback cards with status badges, tag pills, dosing advice blocks
- [ ] **T-017** — Build `SuggestionCardView` — purple-tinted proactive nudge with contextual text and dismiss
- [ ] **T-018** — Build `HomeViewModel` — owns `TestingSessionViewModel`, wires inputs to evaluation engine, manages score state, triggers suggestions after 2 readings, cross-reference updates
- [ ] **T-019** — Assemble `HomeView` — compose all home subviews, wire navigation to detail views, implement debounced input handling (350ms)

#### Phase 4: Detail Views

- [ ] **T-020** — Build `DetailHeroView` — large value display, status badge, target range text
- [ ] **T-021** — Build `RecommendationCardView` with `TargetAdjusterView` — adjustable target within range, live recalculation
- [ ] **T-022** — Build `ProductPickerView` — selectable product buttons with wrong-direction guard
- [ ] **T-023** — Build `DosingResultView` — large amount, unit, alt measurement, weather-aware notes
- [ ] **T-024** — Build `LogAdditionButton` — log action with green confirmation state, persists `ChemicalAddition`
- [ ] **T-025** — Build `TrendChartView` using Canvas/Swift Charts — line chart with target range band, colored dots, area gradient, time filter tabs
- [ ] **T-026** — Build `StatsRowView` (avg/high/low), `TreatmentLogView` (interleaved additions + readings), `ReadingHistoryView` (mini range bars)
- [ ] **T-027** — Build `ChemicalDetailViewModel` — target state, product selection, dose calculation, log persistence, history fetching
- [ ] **T-028** — Assemble `ChemicalDetailView` — compose all detail subviews, wire to view model
- [ ] **T-029** — Implement slide-right/left navigation transition between home and detail views

#### Phase 5: Integration and Polish

- [ ] **T-030** — Persistence: extend existing store for `ChemicalAddition` and `TestingSession` entities
- [ ] **T-031** — Wire `WeatherService` live data into `HomeViewModel` weather strip and evaluation context
- [ ] **T-032** — Testing streak logic: calculate weekly testing consistency, populate streak dots
- [ ] **T-033** — End-to-end flow test: enter readings → see intel → tap detail → adjust target → pick product → log addition → return home → verify score
- [ ] **T-034** — Polish: gauge animation timing, card glow transitions, shimmer effect, haptic feedback on log

### Task Dependencies

| Task | Depends On |
|------|-----------|
| T-002 | T-001 |
| T-003 | T-001 |
| T-004 | T-001 |
| T-005 | — |
| T-006 | T-001, T-002 |
| T-007 | T-001, T-003 |
| T-008 | T-001 |
| T-009 | T-006 |
| T-010 | T-007 |
| T-011 | T-005, T-008 |
| T-012 | T-002, T-005 |
| T-013 | T-001, T-005 |
| T-014 | T-013 |
| T-015 | T-014 |
| T-016 | T-005, T-006 |
| T-017 | T-005, T-006 |
| T-018 | T-006, T-007, T-008, T-015, T-016, T-017 |
| T-019 | T-011, T-012, T-018 |
| T-020 | T-005 |
| T-021 | T-007, T-020 |
| T-022 | T-003, T-007 |
| T-023 | T-007, T-005 |
| T-024 | T-004, T-030 |
| T-025 | T-005 |
| T-026 | T-005, T-004 |
| T-027 | T-006, T-007, T-003, T-004 |
| T-028 | T-020, T-021, T-022, T-023, T-024, T-025, T-026, T-027 |
| T-029 | T-019, T-028 |
| T-030 | T-004 |
| T-031 | T-002, T-018 |
| T-032 | T-004, T-018 |
| T-033 | T-029, T-031 |
| T-034 | T-033 |

### CLAUDE_TASKS.json

```json
[
  {
    "id": "T-001",
    "title": "Define core enums and data types",
    "description": "Create ChemicalType, EvaluationLevel, AdjustDirection enums and EvaluationResult, EvaluationContext structs",
    "dependsOn": [],
    "files": ["Models/ChemicalType.swift", "Models/EvaluationResult.swift"]
  },
  {
    "id": "T-002",
    "title": "Create WeatherSnapshot and extend WeatherService",
    "description": "Define WeatherSnapshot model with UV, water temp estimate, rain 7d, wind. Extend existing WeatherService to populate these fields.",
    "dependsOn": ["T-001"],
    "files": ["Models/WeatherSnapshot.swift", "Services/WeatherService.swift"]
  },
  {
    "id": "T-003",
    "title": "Create Product model and ProductCatalog",
    "description": "Define Product struct with dosing factors, units, notes. Create ProductCatalog with static definitions for all chemicals (Liquid Chlorine, Cal-Hypo, Dichlor, Soda Ash, Borax, Muriatic Acid, Baking Soda, Cyanuric Acid).",
    "dependsOn": ["T-001"],
    "files": ["Models/Product.swift", "Services/ProductCatalog.swift"]
  },
  {
    "id": "T-004",
    "title": "Create ChemicalAddition and TestingSession models",
    "description": "Define ChemicalAddition (product, amount, unit, timestamps, linked readings) and TestingSession (readings collection, score, weather snapshot).",
    "dependsOn": ["T-001"],
    "files": ["Models/ChemicalAddition.swift", "Models/TestingSession.swift"]
  },
  {
    "id": "T-005",
    "title": "Design system foundations",
    "description": "Define color palette (green, amber, red, teal, purple, sky, card backgrounds), typography (Outfit + JetBrains Mono), TagView component (UV, temp, rain, stable, action, cross variants), CardStyle modifier with subtle glow effect.",
    "dependsOn": [],
    "files": ["DesignSystem/Colors.swift", "DesignSystem/Typography.swift", "DesignSystem/TagView.swift", "DesignSystem/CardStyle.swift", "DesignSystem/Animations.swift"]
  },
  {
    "id": "T-006",
    "title": "Implement ChemicalEvaluationEngine",
    "description": "Pure evaluation functions for FC, CC, pH, Alk, CYA. Each takes value + EvaluationContext (all readings + weather) and returns EvaluationResult. Implements cross-referencing: pH references FC, Alk references pH, CYA references FC. Weather context affects feedback text and dosing advice.",
    "dependsOn": ["T-001", "T-002"],
    "files": ["Services/ChemicalEvaluationEngine.swift"]
  },
  {
    "id": "T-007",
    "title": "Implement DosingCalculator",
    "description": "Pure function: (currentValue, targetValue, ChemicalType, Product, poolVolumeGallons) → DosingResult (amount, unit, altAmount, altUnit, notes, weatherTip). Handles wrong-direction guard, already-at-target, and pool volume scaling.",
    "dependsOn": ["T-001", "T-003"],
    "files": ["Services/DosingCalculator.swift"]
  },
  {
    "id": "T-008",
    "title": "Implement ReadinessScoreCalculator",
    "description": "Weighted scoring: FC 35%, pH 30%, Alk 20%, CYA 15%. Takes map of readings + evaluation results, returns 0-100 score. Supports partial scoring when not all chemicals tested.",
    "dependsOn": ["T-001"],
    "files": ["Services/ReadinessScoreCalculator.swift"]
  },
  {
    "id": "T-009",
    "title": "Unit tests for evaluation engine",
    "description": "Test all chemical ranges (ok/warn/crit boundaries), cross-reference behaviors (low FC + high pH, low CYA + low FC root cause), weather impact on feedback text.",
    "dependsOn": ["T-006"],
    "files": ["Tests/ChemicalEvaluationEngineTests.swift", "Tests/CrossReferenceTests.swift"]
  },
  {
    "id": "T-010",
    "title": "Unit tests for dosing calculator",
    "description": "Test each product's dosing math, wrong-direction guard, boundary values, pool volume scaling, alternative unit conversion.",
    "dependsOn": ["T-007"],
    "files": ["Tests/DosingCalculatorTests.swift"]
  },
  {
    "id": "T-011",
    "title": "Build ReadinessGaugeView",
    "description": "Canvas-drawn radial arc gauge. Shows: track, ghost arc at last score (e.g. 82), animated fill for current score, score number + 'Readiness' label, water shimmer effect when score >= 75. Adjacent info: last score badge, date, streak dots, progress bar, tested label.",
    "dependsOn": ["T-005", "T-008"],
    "files": ["Features/Home/ReadinessGaugeView.swift"]
  },
  {
    "id": "T-012",
    "title": "Build WeatherStripView",
    "description": "Horizontal ScrollView of compact weather chips. Each chip: emoji icon, bold value (JetBrains Mono), label. Chips: UV index, temp forecast, rain 7d, wind speed.",
    "dependsOn": ["T-002", "T-005"],
    "files": ["Features/Home/WeatherStripView.swift"]
  },
  {
    "id": "T-013",
    "title": "Build base ChemicalCardView",
    "description": "Reusable card component: rounded-square status dot (colored by eval level), chemical name, number input field (JetBrains Mono 26px), unit label, target range, chevron. Border color and subtle glow change on status. Input field color transitions (green/amber/red).",
    "dependsOn": ["T-001", "T-005"],
    "files": ["Features/Home/ChemicalCardView.swift"]
  },
  {
    "id": "T-014",
    "title": "Build specialized card views",
    "description": "FCCardView: extends base with CC sub-input below divider. PHCardView: gradient range bar (red→green→red) with sliding marker dot. AlkCardView: buffer meter (label + fill bar). CYACardView: shield emoji that activates/deactivates with status text.",
    "dependsOn": ["T-013"],
    "files": ["Features/Home/FCCardView.swift", "Features/Home/PHCardView.swift", "Features/Home/AlkCardView.swift", "Features/Home/CYACardView.swift"]
  },
  {
    "id": "T-015",
    "title": "Build ChemicalGridView",
    "description": "2-column LazyVGrid assembling FC (top-left), pH (top-right), Alk (bottom-left), CYA (bottom-right). Fixed card sizes, 8pt gap.",
    "dependsOn": ["T-014"],
    "files": ["Features/Home/ChemicalGridView.swift"]
  },
  {
    "id": "T-016",
    "title": "Build IntelCardView and IntelPanelView",
    "description": "IntelCardView: chemical name badge (colored), status text, body text with inline TagView pills, optional dosing block. IntelPanelView: VStack of IntelCardViews, empty state with water drop icon.",
    "dependsOn": ["T-005", "T-006"],
    "files": ["Features/Home/IntelCardView.swift", "Features/Home/IntelPanelView.swift"]
  },
  {
    "id": "T-017",
    "title": "Build SuggestionCardView",
    "description": "Purple-tinted card with lightbulb icon, contextual suggestion text (supports bold/inline tags), dismiss button. Appears conditionally based on evaluation context.",
    "dependsOn": ["T-005", "T-006"],
    "files": ["Features/Home/SuggestionCardView.swift"]
  },
  {
    "id": "T-018",
    "title": "Build HomeViewModel",
    "description": "Owns TestingSession state, readings dictionary, triggers ChemicalEvaluationEngine on input changes (350ms debounce), recalculates readiness score, manages suggestion visibility (after 2+ readings), handles cross-reference re-evaluation of all entered chemicals when any one changes.",
    "dependsOn": ["T-006", "T-007", "T-008", "T-015", "T-016", "T-017"],
    "files": ["Features/Home/HomeViewModel.swift"]
  },
  {
    "id": "T-019",
    "title": "Assemble HomeView",
    "description": "Main home container composing: header, WeatherStripView, ReadinessGaugeView, ChemicalGridView, IntelPanelView, SuggestionCardView. Wire navigation to detail views on card tap (outside input area).",
    "dependsOn": ["T-011", "T-012", "T-018"],
    "files": ["Features/Home/HomeView.swift"]
  },
  {
    "id": "T-020",
    "title": "Build DetailHeroView",
    "description": "Large centered value (52pt JetBrains Mono, color-coded), uppercase chemical name label, status badge with dot, target range text below.",
    "dependsOn": ["T-005"],
    "files": ["Features/ChemicalDetail/DetailHeroView.swift"]
  },
  {
    "id": "T-021",
    "title": "Build RecommendationCardView with TargetAdjusterView",
    "description": "Card with contextual 'why' text (weather-tagged), embedded TargetAdjusterView (+/- buttons clamped to safe range, live target display). Conditionally shows when action needed or no reading.",
    "dependsOn": ["T-007", "T-020"],
    "files": ["Features/ChemicalDetail/RecommendationCardView.swift", "Features/ChemicalDetail/TargetAdjusterView.swift"]
  },
  {
    "id": "T-022",
    "title": "Build ProductPickerView",
    "description": "Horizontal row of selectable product buttons. Selection triggers dosing recalculation. Shows wrong-direction warning if incompatible product selected.",
    "dependsOn": ["T-003", "T-007"],
    "files": ["Features/ChemicalDetail/ProductPickerView.swift"]
  },
  {
    "id": "T-023",
    "title": "Build DosingResultView",
    "description": "Large amount display (28pt JetBrains Mono, blue), product name, alternative measurement, pool-size note, weather-aware application tip. Handles no-action-needed state with green confirmation.",
    "dependsOn": ["T-007", "T-005"],
    "files": ["Features/ChemicalDetail/DosingResultView.swift"]
  },
  {
    "id": "T-024",
    "title": "Build LogAdditionButton",
    "description": "Full-width blue button '📝 Log This Addition'. On tap: persists ChemicalAddition to store, transitions to green '✓ Logged' state with haptic. Prevents double-tap.",
    "dependsOn": ["T-004", "T-030"],
    "files": ["Features/ChemicalDetail/LogAdditionButton.swift"]
  },
  {
    "id": "T-025",
    "title": "Build TrendChartView",
    "description": "Canvas-drawn line chart. Target range as green-shaded band with dashed boundaries. Data points as dots (green in-range, amber out). Area gradient fill. Y-axis labels, date x-axis. Time filter tabs (Week/Month/3Mo/Year) above chart.",
    "dependsOn": ["T-005"],
    "files": ["Features/ChemicalDetail/TrendChartView.swift"]
  },
  {
    "id": "T-026",
    "title": "Build StatsRowView, TreatmentLogView, ReadingHistoryView",
    "description": "StatsRowView: 3-column grid (Avg/High/Low). TreatmentLogView: chronological list interleaving ChemicalAdditions (💧 icon) and Readings (📊 icon) with amounts, results, dates. ReadingHistoryView: past readings with mini range bar visualization.",
    "dependsOn": ["T-005", "T-004"],
    "files": ["Features/ChemicalDetail/StatsRowView.swift", "Features/ChemicalDetail/TreatmentLogView.swift", "Features/ChemicalDetail/ReadingHistoryView.swift"]
  },
  {
    "id": "T-027",
    "title": "Build ChemicalDetailViewModel",
    "description": "Owns: selected chemical type, target value (adjustable), selected product, computed dose result, history fetch, addition logging. Publishes changes for live UI updates on target/product change.",
    "dependsOn": ["T-006", "T-007", "T-003", "T-004"],
    "files": ["Features/ChemicalDetail/ChemicalDetailViewModel.swift"]
  },
  {
    "id": "T-028",
    "title": "Assemble ChemicalDetailView",
    "description": "Main detail container: back button, DetailHeroView, RecommendationCardView (conditional), TrendChartView, StatsRowView, TreatmentLogView, ReadingHistoryView. Scrollable.",
    "dependsOn": ["T-020", "T-021", "T-022", "T-023", "T-024", "T-025", "T-026", "T-027"],
    "files": ["Features/ChemicalDetail/ChemicalDetailView.swift"]
  },
  {
    "id": "T-029",
    "title": "Implement navigation transitions",
    "description": "Slide-right transition from home card tap to ChemicalDetailView. Slide-left on back. Use NavigationStack with custom matched geometry or transition modifier. Ensure input stops propagating to navigation (stopPropagation on input taps).",
    "dependsOn": ["T-019", "T-028"],
    "files": ["Features/Home/HomeView.swift", "Features/ChemicalDetail/ChemicalDetailView.swift"]
  },
  {
    "id": "T-030",
    "title": "Persistence for new entities",
    "description": "Extend existing persistence layer to store/fetch ChemicalAddition and TestingSession. CRUD operations for additions. Query support for history by chemical type and date range.",
    "dependsOn": ["T-004"],
    "files": ["Persistence/ChemicalAdditionStore.swift", "Persistence/TestingSessionStore.swift"]
  },
  {
    "id": "T-031",
    "title": "Wire WeatherService to home screen",
    "description": "Connect live WeatherKit data to HomeViewModel. Populate weather strip chips and pass WeatherSnapshot to evaluation context. Handle loading/error states gracefully.",
    "dependsOn": ["T-002", "T-018"],
    "files": ["Features/Home/HomeViewModel.swift", "Services/WeatherService.swift"]
  },
  {
    "id": "T-032",
    "title": "Testing streak logic",
    "description": "Calculate weekly testing consistency from TestingSession history. Populate streak dots (filled = full test, partial = FC+pH only, empty = missed). Display in gauge info area.",
    "dependsOn": ["T-004", "T-018"],
    "files": ["Services/TestingStreakCalculator.swift", "Features/Home/ReadinessGaugeView.swift"]
  },
  {
    "id": "T-033",
    "title": "End-to-end integration test",
    "description": "Manual flow verification: enter readings → see intel update → tap card → see detail with recommendation → adjust target → pick product → see dose → log addition → back to home → verify score. Fix any wiring issues.",
    "dependsOn": ["T-029", "T-031"],
    "files": []
  },
  {
    "id": "T-034",
    "title": "Polish and micro-interactions",
    "description": "Gauge animation easing and timing. Card border glow transitions. Water shimmer Canvas effect. Haptic feedback on log addition and score milestones. Input flash on value entry. FadeUp animation on intel cards.",
    "dependsOn": ["T-033"],
    "files": ["DesignSystem/Animations.swift", "Features/Home/ReadinessGaugeView.swift", "Features/Home/ChemicalCardView.swift"]
  }
]
```

---

## Constraints and Style

- Maintain compatibility with existing PoolBright codebase — extend, don't rewrite
- Prefer `@Observable` (iOS 17 Observation) for new view models unless existing code uses `ObservableObject`
- Keep evaluation engine as pure functions with no UI imports — must be fully unit testable
- Canvas-based custom drawing for gauge and trend charts (not SwiftUI Charts, unless team prefers it for trend lines)
- No new external dependencies — use only Apple frameworks
- Design for future: the evaluation engine should be extensible for additional chemicals (Calcium Hardness, Borates) without structural changes
- All dosing math should use pool volume as a parameter (not hardcoded to 15K gallons)
- Weather data should degrade gracefully — if WeatherKit is unavailable, evaluations still work but without weather-specific advice
