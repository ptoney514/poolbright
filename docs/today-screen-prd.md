# PoolBright — Home Reimagine PRD (mini)

## Product one-liner
A glanceable iOS companion for residential pool owners that turns water chemistry into a single daily score, three balance rings, and one clear next action — inspired by the visual language of Google Health / Apple Fitness.

## Who it's for
Amateur backyard pool owners who don't want to learn chemistry. They want to know: *Is my pool OK right now? If not, what do I add and how much?* Power users (TFP enthusiasts) are a secondary audience served by tap-through detail.

## The problem we're fixing
The current app gates everything behind a chat-style "test → calculate → dose" flow. It feels clunky, doesn't pull users back daily, and buries a strong dosing engine under unnecessary steps. We want a daily-companion feel, not a calculator.

## Visual north star
The four-screen Google Health reference: light near-white background, soft pastel cards with generous radii (~20pt), big donut/score hero, pill-shaped actions, status pills ("In range", "Goal not met"), inline mini sparklines and bar charts, friendly section headers ("Here's how you slept"), 4-tab bottom bar.

Borrow the *layout density and chart language*; do **not** copy Google's exact palette. PoolBright skews aqua/teal with sandy-warm accents.

## Information architecture (4 tabs)
1. **Today** — the hero glance screen
2. **Log** — fast reading entry + treatment missions
3. **Trends** — 7/30/90-day chemistry history
4. **Pool** — pool settings, equipment, share with family

## Screens to mock

### 1. Today (primary — spend the most polish here)
Top-to-bottom:
- **Status header**: small avatar + "Backyard Pool" + tappable settings glyph
- **Hero card**: large donut showing **Pool Score 87 / 100** with label "Excellent" and subtitle "Last tested 4 hrs ago." Below the donut, three small **balance rings**: Sanitizer, pH/Alkalinity, Stabilizer — each closes 0–100%
- **Action row**: two pill buttons — primary "Log reading" (filled aqua) and secondary "Start mission" (outline)
- **"Here's how your pool is today"** section header
- **Insight card**: friendly one-liner + recommended dose. Example: *"Chlorine dropped overnight after yesterday's 94°F heat. Add 12 oz of liquid chlorine to stay ahead."* with an "Add to log" CTA
- **Vitals grid** (2-column, 6 tiles): FC, pH, TA, CYA, CC, Salt. Each tile shows current value, status pill, and a tiny 7-day sparkline
- **Recent doses** list: 3 rows of "Added 16 oz liquid chlorine · Tue 6:42 PM" with the FC delta shown as a small green chip ("+2.4 ppm")

### 2. Log
- **Fast entry sheet** (top of screen, always visible): big numpad-driven inputs for FC and pH only. Optional "+ More" disclosure reveals TA, CYA, CC, Salt
- **"Treatment missions" carousel**: cards like "Shock & Swim · ≈36 hrs", "Algae recovery · 3 days", "Open for season", "Vacation mode". Each card has a soft gradient background and a small illustration
- **Recent activities** list (same row pattern as Today)

### 3. Trends
- Tab segmented control: 7d / 30d / 90d
- Stacked line charts per metric with target band shown as a translucent horizontal stripe. "In range %" pill under each chart
- "Discuss" button (chat coach entry) at the bottom

### 4. Pool
- **Pool card**: name, volume, surface type, sanitizer type — all editable
- **Equipment**: pump, filter, salt cell with maintenance reminders
- **Share with family**: stacked avatars + "Add caretaker"
- **Connected**: WeatherKit toggle, HomeKit toggle (future)

## Key components (build these as reusable views)
- `PoolScoreDonut(score:label:)` — animated stroke fill, large center number
- `BalanceRing(metric:percent:color:)` — small concentric arc set
- `VitalTile(name:value:unit:status:sparkline:)` — soft card, status pill, mini chart
- `MissionCard(title:duration:gradient:icon:)` — carousel cell
- `DoseLogRow(chemical:amount:timestamp:delta:)`
- `StatusPill(label:tone:)` — tones: ok (mint), watch (amber), act (coral), neutral (slate)

## Design tokens
- **Background**: #F7FAFB (light), #0E1418 (dark)
- **Surface**: #FFFFFF / #161C20
- **Primary aqua**: #2BA8C9
- **Deep pool**: #0F4C5C
- **Mint (ok)**: #7FD1A8
- **Amber (watch)**: #F2C063
- **Coral (act)**: #EF7D6A
- **Sand accent**: #F2E6D0
- **Text primary**: #0F1A1F / #E8EEF1
- **Card radius**: 20pt; tile radius 16pt; pill radius 999
- **Spacing scale**: 4 / 8 / 12 / 16 / 20 / 24 / 32
- **Typography**: SF Pro Rounded for numerics (score, vitals values), SF Pro Text for body, SF Pro Display Semibold for section headers
- **Shadow**: subtle, y=4, blur=16, opacity 0.06

## Copy voice
Friendly, plain-English, never alarming. "Your chlorine is a little low — add 12 oz tonight" not "FC: 1.8 ppm — DEFICIENT." Numbers are secondary; meaning is primary.

## Sample data (use this in the mock)
- Pool: "Backyard Pool", 18,000 gal, plaster, liquid chlorine
- Latest reading: FC 2.4, CC 0.2, pH 7.6, TA 90, CYA 50, Salt n/a, water 86°F
- Targets: FC 4–6 (CYA-adjusted), pH 7.4–7.8, TA 70–110, CYA 30–60
- Score: 87 ("Excellent")
- Sanitizer ring: 62%, pH ring: 95%, Stabilizer ring: 88%
- Insight: "Chlorine dropped overnight after yesterday's heat. Add 12 oz of liquid chlorine to stay ahead."
- Recent doses: 16 oz liquid chlorine (Tue 6:42 PM, +2.4 ppm), 4 lbs CYA (last Sat, +20 ppm)

## Out of scope for this mock
- Onboarding flows
- Auth screens
- Apple Watch / widget
- Real network calls — everything is hardcoded sample data

## Deliverable
- One SwiftUI file (`HomeMockView.swift`) plus supporting component views
- iOS 17+ syntax, `@Observable`, no Combine
- Sample data inline; no SwiftData required for the mock
- Light + dark mode preview
- Use SF Symbols freely; placeholder gradients/colors are fine for mission card art
- All colors and spacing referenced via a small `Tokens` enum at the top of the file so I can theme later

## Stretch (only if time)
- Animated score donut on appear (0 → 87 over 0.8s with easing)
- Pull-to-refresh that re-runs a fake "syncing" shimmer on the hero card
- A second mock screen (Log) in the same file, navigable via a tab bar at the bottom
