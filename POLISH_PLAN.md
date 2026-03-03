# PoolBright Polishing Plan

Branch: `codex/polish-ui-iteration`

## Current Status (March 3, 2026)
- Phase 3 Variant B is implemented:
  - Variant-aware theme token layer via `ThemeVariant`.
  - Re-skinned `Home`, `Insights`, `My Pools`, and the custom tab bar.
- Auth reliability fixes are implemented and released:
  - iOS default API base URL now points to the active production worker.
  - Backend signup hashing updated for Cloudflare Workers PBKDF2 limits.
  - Apple sign-in flow hardened for existing-email account linking.

## Goal
Polish the redesigned experience by making multi-water-body management fully functional, enabling reliable live WeatherKit inputs through geocoding, and producing a second visual design direction for product selection.

## Phase 0 - Navigation polish (now)
- Ensure only the custom floating tab bar is shown.
- Confirm no duplicate system tab bar appears in nested `NavigationStack` flows.

Definition of done:
- Tab UI appears once across all tabs.
- Keyboard transitions still hide/show custom bar correctly.
- App builds cleanly.

## Phase 1 - Wire "Add Water Body" to real data flows

### Scope
- Replace concept-only `AddBodyConceptSheet` flow with real create/edit flows backed by SwiftData.
- Add support for water body category (`pool` / `spa`) in persisted model.
- Allow selecting an active body that drives Home/Test/Insights context.

### Work items
1. Data model updates
- Add `waterBodyType` to `Pool` model (default `pool`).
- Add migration-safe fallback mapping for existing rows.

2. Add/edit form implementation
- Convert `AddBodyConceptSheet` to real form fields:
  - Name
  - Type (`Pool`, `Hot Tub / Spa`)
  - Volume
  - Sanitizer
  - Optional location inputs
- Persist new entries to SwiftData.

3. My Pools behavior
- Remove sample-only rows after real data wiring.
- Add edit action per body.
- Keep active-body switching and visual status summaries.

4. Context propagation
- Ensure `AppState.currentPool` updates after create/edit/delete.
- Ensure tabs react to selected active body without stale data.

### Definition of done
- User can add, edit, and select multiple bodies (including spas).
- No sample placeholder needed for common pool+spa scenario.
- Active-body choice is reflected immediately in Home/Test/Insights.

## Phase 2 - Geocoding pipeline for reliable live WeatherKit

### Scope
- Translate zip/city/state into lat/lon at onboarding and profile edit time.
- Save coordinates to `Pool` so WeatherKit uses live location whenever possible.

### Work items
1. Geocoding service
- Implement `GeocodingService` using `CLGeocoder` (or MKLocalSearch fallback if needed).
- Normalize inputs to a single query string.

2. Onboarding integration
- On pool creation, geocode location before save finalization.
- Store `locationLat` / `locationLon` on success.
- Handle failure gracefully with retry and non-blocking fallback.

3. Profile edit integration
- Re-geocode when location fields change.
- Update coordinates and `updatedAt`.

4. Weather consumers
- Ensure `HomeView` and `InsightsView` prefer live WeatherKit when coords exist.
- Keep explicit preview/fallback state when geocode or weather fetch fails.

5. Observability
- Add lightweight logging for geocode/weather failures.
- Add user-facing copy indicating live vs preview weather mode.

### Definition of done
- Most valid U.S. zip/city inputs produce stored coordinates.
- Weather cards show live mode when coordinates exist.
- Preview mode appears only when geocoding/weather fails.

## Phase 3 - Second visual variant (same features, new style direction)

### Scope
- Keep information architecture and functionality identical.
- Produce alternate design language so product can choose direction A or B.

### Variant B design direction
- Light-forward editorial look with airy surfaces.
- Deep navy typography + soft ceramic cards.
- Minimal glass effects, stronger typographic hierarchy.
- Distinct accent (e.g., sun-gold + marine blue), avoiding purple bias.

### Work items
1. Theme token layer
- Introduce variant-aware theme tokens (`ThemeVariant.current`).
- Split color, gradients, surface, and shadow presets by variant.

2. Re-skin key screens
- Home
- Insights
- My Pools
- Custom tab bar

3. Motion tuning
- Keep same animation intent, but adjust timing curves and emphasis for variant style.

4. Preview strategy
- Add side-by-side SwiftUI previews for Variant A vs Variant B on core screens.

### Definition of done
- Variant B can be toggled without code duplication of business logic.
- Same data/actions work identically in both variants.
- Screens are visually distinct enough for stakeholder selection.

## Testing plan
- Unit tests:
  - Geocoding query formatting/parsing helpers.
  - Pool model defaults for new water body type.
- Manual QA:
  - Add/edit/delete multi-body flows.
  - Active body switching across tabs.
  - Geocoding success/failure states.
  - Live vs preview weather labels.
  - Tab bar visibility with keyboard.

## Recommended implementation order
1. Phase 1 (real multi-body data flows).
2. Phase 2 (geocoding + live weather reliability).
3. Phase 3 (second visual variant).

Reasoning:
- Phases 1 and 2 stabilize core data and context behavior first.
- Visual variant work lands on top of stable functional surfaces.
