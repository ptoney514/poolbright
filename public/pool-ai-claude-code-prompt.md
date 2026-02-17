# PoolBright — Claude Code Scaffold & TestFlight Game Plan

## The Game Plan (Read This First)

### What Gets You to TestFlight Fastest

There are three phases. Phase 1 is the demo — a working app with mock data that looks and feels real on a phone. Phase 2 connects the backend. Phase 3 is the AI layer. You can get Phase 1 on TestFlight in a weekend.

```
Phase 1: DEMO (TestFlight in ~1 weekend)
├── Scaffold the project with Claude Code (30 min)
├── Drop in your UX Pilot screens as design reference
├── Build all 4 tabs with hardcoded mock data
├── Wire up navigation between screens
├── Build the guided chat UI (canned conversation, no API)
├── Add onboarding flow
├── Archive → TestFlight
│
Phase 2: BACKEND (~1 week after demo)
├── Neon DB schema (you already have this from our plan)
├── Hono API on Cloudflare Workers
├── Connect iOS app to real API
├── Real readings saved to Neon
│
Phase 3: AI LAYER (~1-2 weeks after backend)
├── Rules engine running server-side
├── LLM integration (system prompt + dosage output)
├── RAG knowledge base with pgvector
├── Real recommendations flowing to the app
```

### Why Demo First?

- You can see it on your actual phone in days, not weeks
- The UX Pilot designs become real — you'll catch layout issues early
- TestFlight gives you a build number and momentum
- Everything visual is decoupled from the backend — swap mock data for real API later
- You can show people what you're building

---

## Step-by-Step: Scaffold Day

### Before You Open Claude Code

1. **Create your project directory:**
```bash
mkdir -p ~/Developer/PoolBright
cd ~/Developer/PoolBright
```

2. **Have your UX Pilot export ready.** You said it's at:
```
/Users/pernelltoney/Downloads/uxpilot-export-1771270126938
```
Copy it into your project as a design reference:
```bash
cp -r /Users/pernelltoney/Downloads/uxpilot-export-1771270126938 ~/Developer/PoolBright/design-reference
```

3. **Open Claude Code in the project directory:**
```bash
cd ~/Developer/PoolBright
claude
```

---

## The Scaffold Prompt (Pre-Filled for PoolBright)

Paste everything below into Claude Code. The discovery questions are already answered — Claude Code will skip straight to generating.

---

I want you to scaffold a new iOS app with a full-stack backend. I've already answered the discovery questions below. Skip the Q&A and generate the scaffold directly.

### Discovery Answers

**1. App name and bundle ID**
- App name: "PoolBright"
- Bundle ID prefix: "com.poolbright"

**2. Scope**
- Full-stack: iOS app + Hono API + Neon Postgres database
- BUT for the initial scaffold, focus on getting the iOS app working with mock data first. Generate the API structure but we'll wire it up in Phase 2.

**3. Authentication**
- Apple Sign In (primary — fastest for iOS)
- Email/password (secondary)
- Guest mode: yes — let users explore the app and add their first reading before requiring sign-up. Gate saving/history behind auth.

**4. Offline-first**
- Yes. Pool owners test water by the pool where signal can be weak.
- Queue readings if offline, sync when back online.
- Cache the most recent 30 readings locally with SwiftData.
- The dosage rules engine should run client-side (zero network needed for calculations).

**5. Key features / screens**

Main tabs (4):
- **Home** (house icon) — Dashboard with pool status, AI insight card, recent readings, primary "Add Reading" CTA
- **Test** (chat bubble icon) — Guided conversational test input. NOT freeform chat. AI asks for one reading at a time (FC → pH → TA → CYA), user types numbers. Ends with recommendation card.
- **History** (clock icon) — Reading history with trend chart (FC and pH lines) and scrollable card list of past readings
- **Pool** (water waves icon) — Pool profile (volume, type, sanitizer, location) and pool stats

Main data entities:
- **Pool**: id, userId, name, volumeGallons, surfaceType (plaster/vinyl/fiberglass), sanitizer (chlorine/salt/bromine), locationZip, locationLat, locationLon
- **Reading**: id, poolId, fc, ph, ta, cya, ch, salt, tempF, waterClarity (clear/hazy/cloudy/green), photoUrl, dosageOutput (JSON), engineVersion, llmResponse, llmModel, llmPromptVersion, userRating, userFeedback, createdAt
- **PromptVersion**: id, version, systemPrompt, description, isActive, createdAt

Detail views:
- Reading detail: tap a reading card → see full recommendation, all values, option to rate
- Pool edit: tap any profile row → edit that field

Special screens:
- **Onboarding**: 4-step flow — pool size (tappable cards, not text field), pool type, sanitizer type, location (auto-detect or zip). Should take under 60 seconds.
- **Recommendation card**: appears in chat after readings submitted. Shows dosage in cups/ounces, what's good, when to retest. This is the core value of the app.

**6. Design preferences**
- Primary accent color: #0A7EA4 (pool teal)
- Secondary accent: #00C9A7 (aqua green, used for CTAs and positive states)
- Success: #27AE60
- Warning: #F5A623
- Error: #E74C3C
- Background: #F0F7FA (soft blue-gray)
- Cards: #FFFFFF
- Text primary: #1A2B3C
- Text secondary: #6B8299
- Font style: sans-serif (modern/clean) — SF Pro for body, SF Mono for chemical readings and numeric data
- Both light and dark mode

**7. Third-party integrations**
- Analytics: PostHog (set up the SDK, we'll configure events later)
- Error monitoring: Sentry
- Image loading: Kingfisher (for future photo analysis feature)
- Animations: Lottie for splash screen and onboarding transitions

**8. Widget extension**
- Yes — a simple Home Screen widget showing:
  - Pool status badge (Good / Attention / Urgent)
  - Last FC and pH readings
  - "Last tested X days ago"
  - Tap to open app

**9. Special requirements**

**Dosage Rules Engine (client-side):**
The most important piece of the app runs entirely on-device with zero network dependency. Include a `DosageEngine` service in the iOS app:

```swift
// Core calculation — no AI, no network, pure math
struct DosageEngine {
    // CYA-adjusted FC targets from TFP Pool School
    static let cyaTargets: [Int: (min: Double, target: Double, shock: Double)] = [
        0:   (1, 3, 10),
        20:  (2, 3, 10),
        30:  (2, 4, 12),
        40:  (3, 5, 16),
        50:  (4, 6, 20),
        60:  (5, 7, 24),
        70:  (6, 8, 28),
        80:  (7, 9, 31),
    ]
    
    static func calculate(pool: Pool, reading: Reading) -> [DosageAction] {
        // ... returns array of DosageAction with chemical, amountOz, 
        // amountFriendly, reason, urgency, safetyNote
    }
}
```

This engine must be in the iOS app from day one, even in the mock-data demo. It's what makes the recommendation card feel real.

**Guided Chat (NOT freeform):**
The Test tab is a conversation state machine, not a chatbot. Most "turns" are template strings — no LLM call needed:
- State: `askFC` → `askPH` → `askTA` → `askCYA` → `askMore` → `generating` → `showResults` → `askFeedback`
- Only `showResults` will eventually call an LLM. For the demo, generate the recommendation from DosageEngine + a canned-but-smart template.
- The user input parser should handle natural language: "about 2", "7.4", "two-ish", "just fc and ph today" (to skip optional params)

**Status Badge System:**
Used consistently across ALL screens:
- Good (green #27AE60): all readings in range
- Attention (amber #F5A623): one or more slightly off
- Urgent (red #E74C3C): dangerously off, needs action now

**Weather Integration Placeholder:**
Don't integrate WeatherKit yet, but structure the code so weather data can be injected into:
- Home screen AI insight card
- Recommendation context ("With today's 92°F forecast...")
- Notification text

**Mock Data for Demo:**
Include realistic mock data so the demo feels alive:
- Pool: "Backyard Pool", 15,000 gal, in-ground, plaster, chlorine, Omaha NE
- 10 readings spanning the last 3 weeks with varying values (some good, some with low FC, one "green pool" event)
- Pre-populated chat conversation showing the guided flow
- The recommendation card should use REAL calculations from DosageEngine, not hardcoded text

---

### After generating the scaffold, also create:

**`design-reference/README.md`** explaining:
- The UX Pilot export in this folder is the design target
- Screen-by-screen mapping: which exported screen maps to which Swift view
- Color tokens from the design should match Theme.swift exactly

**`DEVELOPMENT.md`** with:
- Phase 1 checklist: what to build for the TestFlight demo
- Phase 2 checklist: backend connection
- Phase 3 checklist: AI layer integration
- How to run the dosage engine tests
- How to archive and upload to TestFlight

---

### Code Style Requirements

Follow these conventions:

**Swift:**
- Use `@Observable` (not ObservableObject/@Published)
- Use `@MainActor` on ViewModels and singletons
- Use `async/await` (not Combine/closures)
- Use `#if DEBUG` for development-only code
- Use Swift Testing (`@Suite`, `@Test`, `#expect`) not XCTest for unit tests
- Use `Theme.*` tokens for ALL visual constants — never hardcode colors or spacing
- Prefer `struct` for views, `final class` for ViewModels

**Architecture:**
- Feature-based file organization
- Repository pattern for data access
- Actor-based API client for thread safety
- Singleton pattern for auth manager and network monitor
- Mutation record queue for offline-first sync
- Per-tab NavigationStack with enum-based routes
- DosageEngine as a pure static struct — no dependencies, fully testable

---

### Reference: UX Pilot Screen → Swift View Mapping

| UX Pilot Screen | Swift View | Tab |
|---|---|---|
| Home / Dashboard | `HomeView.swift` | Home |
| Guided Test Input | `TestFlowView.swift` | Test |
| Reading History | `HistoryView.swift` | History |
| Pool Profile | `PoolProfileView.swift` | Pool |
| Onboarding (4 steps) | `OnboardingFlowView.swift` | Pre-auth |
| Reading Detail | `ReadingDetailView.swift` | Push from History |
| Recommendation Card | `RecommendationCardView.swift` | Component in TestFlow |

---

*Generate all files. Use the UX Pilot designs in `design-reference/` as the visual target. Prioritize getting a working demo with mock data that looks production-quality on an iPhone.*
