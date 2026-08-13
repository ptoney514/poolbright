# Design System: PoolBright iOS

## 1. Visual Theme & Atmosphere
PoolBright should feel like a premium water-management product built for people standing beside the pool, not a generic utility app. The atmosphere is calm, clear, and technically confident: deep-water blues, airy surfaces, crisp typography, and purposeful motion. The interface should feel modern and alive without becoming playful, noisy, or gimmicky.

Design for iPhone first. Favor focused, action-oriented screens with progressive disclosure. Put the most useful information first: current pool status, what needs attention, what to do next, and how recent trends explain that recommendation.

The visual identity should preserve PoolBright's signature water language:
- Deep navy and electric blue gradients for hero areas
- Soft ice-blue or blue-gray backgrounds in light mode
- White or lightly frosted cards
- Aqua/teal reserved for positive states and high-confidence actions
- Monospaced numeric treatment for readings, dosage amounts, and trend labels

## 2. Color Palette & Roles
- **Midnight Water** (`#04112F`) — darkest brand anchor, hero depth, deep header backgrounds
- **Deep Current** (`#0B2E7A`) — secondary hero gradient stop, high-emphasis surfaces
- **Electric Azure** (`#1A67FF`) — active data highlights, chart emphasis, selected controls
- **Pool Teal** (`#0A7EA4`) — primary brand action tone for buttons and focus states
- **Aqua Signal** (`#00C9A7`) — positive state, success reinforcement, healthy-water highlights
- **Sky Accent** (`#29D2FF`) — restrained secondary glow within water gradients, not for large text
- **Soft Mist Background** (`#F0F7FA`) — primary app canvas in light mode
- **Cool Light Surface** (`#EDF3FF`) — alternate background sections and grouped containers
- **Pure Surface** (`#FFFFFF`) — cards, sheets, input surfaces
- **Ink Blue** (`#1A2B3C`) — primary text
- **Slate Secondary** (`#6B8299`) — secondary labels, helper copy, timestamps
- **Success** (`#27AE60`) — good chemistry state
- **Warning** (`#F5A623`) — attention-needed state
- **Error** (`#E74C3C`) — urgent or unsafe state

Color usage rules:
- Use the deep navy to azure family as the main brand signature.
- Reserve aqua/green for healthy states, confirmation, and “good” outcomes.
- Use gradients in hero regions, primary CTAs, and data-driven highlight moments only.
- Avoid using multiple competing accent colors on the same screen.
- Dark mode should feel like submerged depth, not black glass. Use deep blue-black surfaces instead of pure black.

## 3. Typography Rules
- **Primary type:** SF Pro Display / SF Pro Text
- **Numeric type:** SF Mono for readings, dosage amounts, timestamps, and chart values
- **Display hierarchy:** bold, compact, and confident, but never oversized for the sake of drama
- **Body copy:** concise, plain-language, and instructional
- **Labels:** short and highly scannable

Type behavior:
- Pool chemistry values should feel instrument-grade. Use monospaced numerals for all measurements.
- Use tighter tracking for hero metrics and dashboard headings.
- Keep line lengths short on explanatory text inside insight cards and recommendations.
- Use color and weight to create hierarchy before using very large type.

## 4. Component Stylings
- **Hero headers:** mesh or liquid water gradients with subtle light bloom and restrained depth
- **Cards:** generously rounded (`16-24px` feel), white or frosted, whisper-soft shadow, optional glass stroke
- **Primary buttons:** wide, high-confidence, gradient or solid Pool Teal treatment, tactile press feedback
- **Secondary buttons:** quiet outline or soft-tint pills
- **Inputs:** large tap targets, strong numeric focus, supportive helper text, obvious selected state
- **Status badges:** pill-shaped, compact, icon plus label, color-coded by chemistry state
- **Charts:** clean, data-forward, with target bands, confidence zones, annotations, and touch affordances
- **Bottom navigation:** floating or softly elevated; should feel modern and light, not bulky
- **Loading states:** skeleton cards, shimmering range bars, or animated score build; do not use generic spinners if avoidable

## 5. Layout Principles
- Design every screen around one dominant user intention.
- Make “test your water” and “what should I do next?” easy to find within one glance.
- Prioritize summary before detail, then let detail expand naturally through drill-down cards or segmented sections.
- Group weather, chemistry, and treatment guidance so the user can understand cause and effect.
- Keep analytics accessible but not buried. Trend, dosage history, and reporting should be reachable from the home dashboard and chemical detail views.
- Use clear content tiers:
  1. Immediate state
  2. Recommended action
  3. Trend explanation
  4. Historical reporting

## 6. Motion & Interaction
- Use spring-based iOS motion with a premium, fluid feel
- Animate score changes, chart reveals, chip selection, card expansion, and CTA emphasis
- Let important values count up smoothly instead of snapping
- Use subtle shimmer or water-ripple behavior in hero moments when the pool is in a healthy state
- Use staggered reveals for grouped content after a test result is processed
- Animate with restraint: motion should clarify state changes, not decorate empty space

Recommended motion moments:
- Readiness gauge animates from last known score to current score
- Weather and chemistry insight chips fade/slide into place as context arrives
- Trend chart line draws in with target band already visible
- Test step transitions slide like native iOS cards, not chat bubbles
- Recommendation cards expand to reveal dosage reasoning and application timing

## 7. Product Experience Priorities
- Replace “boring data dump” behavior with guided, decision-ready reporting
- Make analytics feel useful, not just decorative
- Surface the why behind recommendations: UV, rain, temperature, recent treatment, and test history
- Show confidence and stability over time, not just one-off measurements
- Make the redesign feel native to iOS while still distinctly PoolBright

Core screens to support:
- Home / command center
- Guided test flow
- Test result summary
- Chemical detail analytics
- Reporting / insights
- My Pools / More

## 8. Anti-Patterns (Banned)
- No generic fintech/dashboard look
- No purple neon SaaS glow
- No crowded home screen with every feature competing at once
- No faux-chat test flow unless it clearly improves speed and comprehension
- No flat white screens with isolated cards and no atmosphere
- No tiny charts with unreadable labels
- No hidden analytics behind deep navigation
- No generic circular loading spinner as the main loading moment
- No loud glassmorphism everywhere; use it selectively
- No emoji-led UI language
- No overly game-like scoring visuals
