# PoolBright V7 Claude Code Implementation Plan

## Goal

Implement the v7 redesign from [design/POOLBRIGHT_V7_SPEC.md](/Users/pernelltoney/Projects/poolbright/design/POOLBRIGHT_V7_SPEC.md) and the HTML prototypes in `design/pool-v4.html` and `design/pool-v7.html`, using Claude Code with multiple agents working in parallel on non-overlapping files.

This plan is adjusted for the actual PoolBright repo. It should be treated as the handoff source of truth, with [CLAUDE_TASKS.json](/Users/pernelltoney/Projects/poolbright/CLAUDE_TASKS.json) used for file ownership and dependency ordering.

## Repo-Specific Adjustments

The spec is directionally correct, but several parts need to be adapted to the current app:

1. Keep the existing aggregate `Reading` model.
Current `Reading` already represents a full test snapshot with `fc`, `ph`, `ta`, `cya`, `ch`, `salt`, `tempF`, and `createdAt` in [Reading.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Models/Reading.swift). Do not refactor it into one-row-per-chemical records.

2. Prefer extending `ChemicalLog` over creating a second treatment-log model.
The app already persists additions through [ChemicalLog.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Models/ChemicalLog.swift) and the quick-log sheet in [MainTabView.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/App/MainTabView.swift). Extend this model with optional v7 metadata instead of introducing a parallel `ChemicalAddition` model unless a hard blocker appears.

3. Use the repo’s real folder layout.
New logic belongs under `PoolBright/PoolBright/Core/*`, reusable UI belongs under `PoolBright/PoolBright/SharedComponents/*`, and feature UI belongs under `PoolBright/PoolBright/Features/*`.

4. Keep persistence in SwiftData with the existing repository pattern.
The repo already uses [ReadingRepository.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Repositories/ReadingRepository.swift) and [PoolRepository.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Repositories/PoolRepository.swift). Extend that pattern instead of creating a new `Persistence/Store` layer.

5. Avoid type-name collisions already present in the app.
There is already a `RecommendationCardView` in [Features/Test/RecommendationCardView.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Features/Test/RecommendationCardView.swift) and a `TrendChartView` in [Features/History/TrendChartView.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Features/History/TrendChartView.swift). New v7 detail components should use distinct names like `ChemicalActionCardView` and `ChemicalTrendChartView`.

6. Home navigation needs scaffolding before detail flows can exist.
`HomeView` is not currently embedded in a `NavigationStack` in [MainTabView.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/App/MainTabView.swift). The lead agent should add that before wiring card-to-detail transitions.

7. Keep tests in Swift Testing style.
Existing tests use the `Testing` package style in [DosageEngineTests.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBrightTests/DosageEngineTests.swift) and [StatusCalculatorTests.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBrightTests/StatusCalculatorTests.swift). New tests should match that style.

8. Treat custom fonts as optional polish.
The repo currently has no bundled `Outfit` or `JetBrains Mono` assets and no `UIAppFonts` entries in [PoolBrightInfo/Info.plist](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBrightInfo/Info.plist). Default to existing typography unless design fidelity explicitly warrants a font-asset pass.

## Recommended Architecture

### Keep and extend current core models

- Extend `Reading` with v7-specific fields only where necessary.
Suggested additions:
  - `cc: Double?`
  - `readinessScore: Int?`
  - `weatherSnapshotJSON: String?`
  - Optional computed property to decode/encode a `WeatherSnapshot` struct

- Extend `ChemicalLog` instead of replacing it.
Suggested additions:
  - `chemicalTypeRaw: String?`
  - `productName: String?`
  - `sourceReadingId: UUID?`
  - `resultNote: String?`

- Keep `Pool` largely intact.
Do not create a parallel `ChemicalConfig` layer unless the existing app truly needs per-pool custom targets in this iteration.

### Add pure engines beside the existing dosage/status stack

- Add a new `ChemicalEvaluationEngine` for v7 contextual feedback.
- Add `ReadinessScoreCalculator` for weighted session scoring.
- Add `TestingSuggestionEngine` for proactive nudges.
- Add `ProductCatalog` and `DosingCalculator` for detail-page dosing.
- Leave [DosageEngine.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Engine/DosageEngine.swift) and [StatusCalculator.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Engine/StatusCalculator.swift) in place, then optionally reuse or delegate later.

### Weather integration

- Extend [WeatherService.swift](/Users/pernelltoney/Projects/poolbright/PoolBright/PoolBright/Core/Services/WeatherService.swift) instead of replacing it.
- Use the current WeatherKit path for current conditions first.
- Add richer data only if the API surface is available in the project’s deployment target.
- Degrade gracefully when UV, rain history, or forecast data is unavailable.

### New feature areas

- Keep home components under `Features/Home/`.
- Create a new `Features/ChemicalDetail/` folder for the slide-in detail experience.
- Put common visual primitives in `SharedComponents/` or `Core/Theme/Theme+V7.swift` rather than inflating the existing `Theme.swift` file.

## File Mapping From Spec To Repo

| Spec path | Repo path |
| --- | --- |
| `Models/*` | `PoolBright/PoolBright/Core/Models/*` |
| `Services/*` | `PoolBright/PoolBright/Core/Services/*` or `Core/Engine/*` |
| `DesignSystem/*` | `PoolBright/PoolBright/Core/Theme/*` and `SharedComponents/*` |
| `Persistence/*` | `PoolBright/PoolBright/Core/Repositories/*` |
| `Tests/*` | `PoolBright/PoolBrightTests/*` |
| `Features/ChemicalDetail/*` | `PoolBright/PoolBright/Features/ChemicalDetail/*` |

## Agent Strategy

### Lead agent responsibilities

- Read this plan and `CLAUDE_TASKS.json`.
- Create the main execution branch and assign tasks strictly by `files` ownership.
- Reserve these files for lead-only integration unless a dependent task explicitly owns them:
  - `PoolBright/PoolBright/Features/Home/HomeView.swift`
  - `PoolBright/PoolBright/Features/Home/HomeViewModel.swift`
  - `PoolBright/PoolBright/App/MainTabView.swift`
  - `PoolBright/PoolBright/Core/Navigation/Routes.swift`
  - `PoolBright/PoolBright.xcodeproj/project.pbxproj`
- Merge engine/model work before UI composition.
- Run the final verification pass.

### Suggested team split

- Agent A: core models, repositories, weather extensions
- Agent B: evaluation, scoring, dosing, suggestion engines
- Agent C: home UI primitives and gauge/weather strip
- Agent D: chemical detail UI and history/chart components
- Agent E: tests and regression coverage
- Lead: integration, navigation, conflict resolution, project wiring, final polish

## Execution Order

### Phase 1: Core data and engine foundation

- Land core enums, structs, and product catalog first.
- Extend `Reading` and `ChemicalLog` with backward-compatible optional fields.
- Add repositories/query helpers needed by charts and treatment history.
- Build pure evaluation, scoring, suggestion, and dosing logic before UI integration.

### Phase 2: Home primitives

- Add theme extensions and reusable card/tag modifiers.
- Build `ReadinessGaugeView`, `WeatherStripView`, and the four chemical card variants.
- Build the intel and suggestion panels against stubbed view-model data.

### Phase 3: Home integration

- Rewrite `HomeViewModel` around an active testing draft.
- Debounce inputs at 350 ms.
- Re-evaluate all entered chemicals when any value changes.
- Compute readiness score and suggestion state from pure engines.
- Embed Home inside a navigation container and wire card taps to detail routes.

### Phase 4: Chemical detail feature

- Create `Features/ChemicalDetail/`.
- Build hero, action card, product picker, dosing result, log CTA, trend chart, stats row, treatment log, and reading history components.
- Use repository queries to drive chart/history sections.
- Keep naming distinct from existing `RecommendationCardView` and `TrendChartView`.

### Phase 5: Integration and polish

- Ensure quick-log flows still compile and remain backward compatible.
- Serialize any `.xcodeproj` edits into one final task.
- Run targeted tests plus a manual end-to-end flow.
- Apply motion/haptic polish only after the feature works end to end.

## Quality Gates

The lead agent should not mark the effort complete until all of the following are true:

1. Home shows the v7 structure: weather strip, readiness gauge, 2x2 chemical grid, intel panel, and proactive suggestion card.
2. Chemical card input changes trigger contextual re-evaluation after debounce.
3. Detail pages exist for FC, pH, alkalinity, and CYA and can be reached from Home.
4. Detail pages can calculate dose, select products, and log an addition through `ChemicalLog`.
5. Charts and history render from real repo data, not placeholder arrays.
6. Existing quick chemical logging still works.
7. Existing `DosageEngineTests` and `StatusCalculatorTests` still pass.
8. New Swift Testing suites pass for evaluation, dosing, scoring, and home-view-model logic.

## Known Risk Areas

- SwiftData schema evolution for `Reading` and `ChemicalLog`
- Home navigation because the Home tab currently lacks `NavigationStack`
- Xcode project file conflicts if multiple agents add new files at once
- WeatherKit scope mismatch between current service code and spec ambitions
- Type collisions if generic names from the spec are reused unchanged
- Replacing too much of `HomeView.swift` at once instead of assembling from smaller views

## Assumptions

- The v7 redesign should preserve the app’s existing local-first architecture.
- `Reading` remains the source of truth for completed tests.
- `ChemicalLog` remains the source of truth for logged additions.
- Weather detail should enhance guidance when available, but the feature must remain functional without full weather context.
- Existing tabs outside Home remain behaviorally stable unless the lead agent finds a necessary navigation or compile fix.

## Suggested Claude Code Kickoff Prompt

```md
Read `/Users/pernelltoney/Projects/poolbright/CLAUDE_V7_IMPLEMENTATION_PLAN.md` and `/Users/pernelltoney/Projects/poolbright/CLAUDE_TASKS.json` first.

You are the lead agent for the PoolBright v7 redesign. Follow the task dependency graph and use parallel subagents only when their `files` arrays do not overlap. Do not refactor the repo to match the generic spec structure. Instead:

- Keep `Reading` as the aggregate test snapshot model.
- Extend `ChemicalLog` instead of introducing a second treatment-log model unless blocked.
- Use `Core/Engine`, `Core/Models`, `Core/Repositories`, `Core/Services`, `Core/Theme`, `SharedComponents`, and `Features/*` paths that already exist in this repo.
- Avoid naming collisions with existing `RecommendationCardView` and `TrendChartView`.
- Serialize edits to `HomeView.swift`, `HomeViewModel.swift`, `MainTabView.swift`, `Routes.swift`, and `project.pbxproj`.
- Match the project’s existing Swift Testing style.

Start by assigning Phase 1 tasks, then integrate Home, then Chemical Detail, then tests and polish.
```
