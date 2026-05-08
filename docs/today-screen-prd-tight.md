# PoolBright — Today Screen Mock (tight brief)

## Goal
One iOS Today screen that makes a residential pool owner feel "I know my pool's status in 2 seconds." Visual language: Google Health / Apple Fitness — soft cards, big donut, mini sparklines, friendly copy.

## Layout (top → bottom)
1. **Header** — "Backyard Pool" title, small avatar right, settings glyph
2. **Hero card** — Pool Score donut **87 / 100**, label "Excellent", subtitle "Last tested 4 hrs ago"
3. **Three balance rings** under the score — Sanitizer 62%, pH 95%, Stabilizer 88%
4. **Action row** — pill button "Log reading" (filled aqua) + "Start mission" (outline)
5. **Insight card** — *"Chlorine dropped overnight after yesterday's heat. Add 12 oz of liquid chlorine to stay ahead."* with "Add to log" CTA
6. **Vitals grid** (2 cols × 3 rows) — FC, pH, TA, CYA, CC, Salt. Each tile: value, status pill, 7-day sparkline
7. **Recent doses** — 3 rows: chemical + amount + timestamp + delta chip ("+2.4 ppm")

## Sample data
- Latest: FC 2.4, CC 0.2, pH 7.6, TA 90, CYA 50, Salt n/a
- Targets: FC 4–6, pH 7.4–7.8, TA 70–110, CYA 30–60
- Score 87, Sanitizer 62%, pH 95%, Stabilizer 88%
- Recent: "16 oz liquid chlorine · Tue 6:42 PM · +2.4 ppm"; "4 lbs CYA · Sat · +20 ppm"

## Tokens
- Bg #F7FAFB · Surface #FFFFFF · Primary aqua #2BA8C9 · Deep pool #0F4C5C
- Mint #7FD1A8 (ok) · Amber #F2C063 (watch) · Coral #EF7D6A (act) · Sand #F2E6D0
- Card radius 20 · Tile radius 16 · Pill radius 999
- Spacing 4 / 8 / 12 / 16 / 20 / 24 / 32
- SF Pro Rounded for numerics, SF Pro Text for body
- Shadow: y=4, blur=16, opacity 0.06

## Copy voice
Plain English, never alarming. Meaning before numbers.

## Components to factor out
`PoolScoreDonut`, `BalanceRing`, `VitalTile`, `StatusPill`, `DoseLogRow`, `InsightCard`.

## Deliverable
One SwiftUI file, iOS 17+, hardcoded sample data, light + dark previews, all colors via a `Tokens` enum at top of file. No network, no SwiftData.

## Stretch
Animate donut 0 → 87 on appear (0.8s ease-out).
