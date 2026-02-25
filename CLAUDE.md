# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

PoolBright is a pool water chemistry management app: an iOS SwiftUI client with a Cloudflare Workers backend (Hono + Drizzle + Neon Postgres). Users test their pool water via a guided chat, and the app calculates chemical dosing recommendations using CYA-adjusted targets.

## Build & Test Commands

### iOS (Xcode project at `PoolBright/PoolBright.xcodeproj`)
```bash
# Run all unit tests
xcodebuild test -scheme PoolBright -project PoolBright/PoolBright.xcodeproj -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Build only
xcodebuild build -scheme PoolBright -project PoolBright/PoolBright.xcodeproj -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Tests use **Swift Testing** (`@Suite`, `@Test`, `#expect`) — not XCTest. Test files are in `PoolBright/PoolBrightTests/`.

### Backend API (`api/` directory)
```bash
cd api && npm run dev          # Local Wrangler dev server at localhost:8787
cd api && npm run deploy       # Deploy to Cloudflare Workers
cd api && npm run db:generate  # Generate Drizzle migrations
cd api && npm run db:migrate   # Apply migrations to Neon
```

## Repository Layout

```
PoolBright/PoolBright/         # iOS app source (SwiftUI, SwiftData)
  App/                         # AppState, ContentView, MainTabView, PoolBrightApp
  Core/
    Engine/                    # DosageEngine, InputParser, StatusCalculator, WeatherAdvisor
    Models/                    # SwiftData @Model: Pool, Reading, MutationRecord, TreatmentMission
    Services/                  # APIClient (actor), AuthManager, SyncManager, EntitlementManager
    Theme/Theme.swift          # All design tokens — colors, spacing, radii, glass effects, animations
    Repositories/              # PoolRepository, ReadingRepository
  Features/                    # Feature-based folders: Home, Test, History, Insights, MyPools, Onboarding, Monetization
  SharedComponents/            # Reusable UI components
  MockData/                    # MockDataProvider with realistic pool reading arcs
PoolBright/PoolBrightTests/    # Unit tests (Swift Testing)
PoolBright/PoolBrightWidget/   # Home screen widget extension
api/src/                       # Hono backend
  routes/                      # auth.ts, pools.ts, readings.ts
  middleware/auth.ts           # JWT verification middleware
  db/schema.ts                 # Drizzle schema: users, pools, readings, promptVersions
  lib/                         # auth helpers (bcrypt, JWT), email (Resend)
```

## Architecture

### iOS Patterns
- **@Observable** (not ObservableObject) for all state. AppState is the root, injected via `.environment()`.
- **@MainActor** on all ViewModels (which are `final class`). Views are `struct`.
- **async/await** everywhere — no Combine in new code. APIClient is an `actor` for thread safety.
- **SwiftData** for offline-first persistence. SwiftData container set up in `PoolBrightApp.swift`.
- **Offline sync**: `SyncManager` queues mutations as `MutationRecord` in SwiftData, syncs when `NetworkMonitor` reports connectivity.
- **Xcode project uses `PBXFileSystemSynchronizedRootGroup`** (objectVersion 77) — files in `PoolBright/PoolBright/` are auto-included without explicit file references.

### Test Chat FSM
`TestChatViewModel` is a **finite state machine**, not freeform LLM chat:
- States: `askFC → askPH → askTA → askCYA → askMore → generating → showResults → askFeedback`
- `InputParser` handles natural language ("about 2", "7.4", "just fc today")
- `DosageEngine` is pure static math (no network, no side effects) — computes all dosing from pool volume + reading values
- No LLM currently — results generated from engine + templates

### CYA-Adjusted Dosing
DosageEngine interpolates FC targets from TFP's CYA table. Chemical formulas scale with `poolGallons / 10_000`. Engine is fully tested — see `DosageEngineTests.swift`.

### Theme System
`Theme.swift` is the single source of truth: `Theme.Colors.*`, `Theme.Spacing.*`, `Theme.Radii.*`, `Theme.Typography.*`, `Theme.Glass.*`, `Theme.Animations.*`. Never hardcode colors or spacing. Use view modifiers `.cardStyle()`, `.glassCard()`, `.adaptiveCardStyle()`.

### Backend
- Hono routes behind JWT auth middleware. Token from Apple Sign In or email/password flow.
- Drizzle ORM with `@neondatabase/serverless` driver.
- All pool/reading endpoints scoped to authenticated `userId`.
- Env vars: `JWT_SECRET`, `DATABASE_URL`, `RESEND_API_KEY` (set via Cloudflare secrets).

## Xcode Project Details
- **Bundle ID**: `com.poolbright.app` | **Team**: D8ZN46PWMG
- **Deployment target**: iOS 26.0
- **3 targets**: PoolBright (app), PoolBrightTests, PoolBrightWidget
- **Entitlements**: WeatherKit, Apple Sign In, App Groups (`group.com.poolbright.shared`)
- Widget Info.plist is at `PoolBrightWidgetInfo/Info.plist` (outside sync group to avoid duplicate plist error)
