# PoolBright Stitch Prompts

These prompts are written for Google Stitch. Start by giving Stitch the shared design system from [.stitch/DESIGN.md](/Users/pernelltoney/Projects/poolbright/.stitch/DESIGN.md), then use one concept prompt at a time.

If you want Stitch to generate both directions, run each prompt separately so the concepts stay distinct.

## Shared Context

PoolBright is an existing iOS app for pool water testing, dosing guidance, analytics, and weather-aware pool maintenance. The current app has useful information but feels flat, repetitive, and hard to navigate. The redesign should feel sleek, modern, premium, and genuinely useful for a pool owner standing outside testing their water in real time.

Keep the brand language aligned to PoolBright:
- deep navy, electric blue, pool teal, aqua highlights
- airy light backgrounds and white/frosted cards
- SF Pro for UI, SF Mono for readings and dosage values
- premium water-inspired motion and layered gradients
- utility-first clarity over decorative clutter

Product goals:
- make it faster to understand pool health at a glance
- improve access to analytics, trends, and treatment reporting
- use animation to clarify feedback and status changes
- reduce cognitive load in testing and recommendation flows
- make the app feel more like a smart iOS product and less like a basic card list

Required screens in each concept:
1. Home dashboard
2. Guided test flow
3. Test result summary
4. Chemical detail analytics screen
5. Reporting / insights screen
6. My Pools or More screen

---

## Concept 1: PoolBright Command Center

Use this as a full Stitch prompt:

```md
Design a premium iPhone app concept for PoolBright called "PoolBright Command Center." The app is for pool owners who test their water, track chemistry, understand weather impact, and get personalized treatment recommendations. The current app already has strong information, but it feels boring and too hard to navigate. Redesign it to feel sleek, modern, useful, and distinctly native to iOS.

Overall vibe: calm technical confidence, water-inspired depth, premium utility, motion-rich but restrained. Think intelligent pool operations dashboard, not generic SaaS and not playful consumer wellness.

DESIGN SYSTEM (REQUIRED):
- Platform: iOS mobile-first, iPhone 16 Pro sized frames
- Visual style: premium water-tech aesthetic with deep navy to azure gradient hero areas, soft mist backgrounds, white or lightly frosted cards, high-clarity typography, restrained glass material
- Palette: Midnight Water #04112F, Deep Current #0B2E7A, Electric Azure #1A67FF, Pool Teal #0A7EA4, Aqua Signal #00C9A7, Soft Mist #F0F7FA, Pure Surface #FFFFFF, Ink Blue #1A2B3C, Slate Secondary #6B8299, Success #27AE60, Warning #F5A623, Error #E74C3C
- Typography: SF Pro Display and SF Pro Text for interface copy, SF Mono for chemical readings, dosage amounts, timestamps, and chart labels
- Shape language: generously rounded cards, floating bottom nav, compact pills, soft shadows, selective glass strokes
- Motion: spring-based transitions, animated readiness gauge, chart draw-in, count-up values, staggered insight reveals, subtle water shimmer when status is healthy

PRODUCT STRUCTURE:
1. Home Dashboard:
Create a high-utility command center. Top area should include pool identity, last test timestamp, and a living readiness or stability score with animation cues. Include a compact weather impact strip, a row or grid of key chemistry metrics, and a clearly prioritized "what to do next" area. Make analytics previewable directly on home rather than hidden behind menus.

2. Guided Test Flow:
Replace boring step-by-step screens with a more elegant guided testing experience. Use card transitions or horizontally paging modules instead of chat bubbles. Each step should feel fast, tactile, and instrument-like. Show progress clearly. Numeric entry should feel premium and confident. Water clarity and non-numeric states should use rich option cards.

3. Test Result Summary:
Design a result screen that feels rewarding and informative. If the pool is healthy, the app should celebrate with subtle, premium motion rather than childish gamification. If something is off, clearly separate urgent actions from educational context. Include dosage recommendations, confidence indicators, and "retest in X days" guidance.

4. Chemical Detail Analytics:
Create a dedicated analytics screen for a single chemical like Free Chlorine or pH. Include a hero metric, current status, target band, interactive trend chart, recent treatment timeline, and a dosage calculator panel. Show the relationship between current reading, past additions, and likely causes such as UV, heat, rain, or stabilizer level.

5. Reporting / Insights:
Design a richer reporting screen that makes trends genuinely useful. Include weekly and monthly stability scoring, chemistry trend summaries, testing streaks, treatment effectiveness, weather correlation, and anomaly detection. Make the charts beautiful, readable, and actionable. Use layered cards or sections that feel editorial and analytical.

6. My Pools / More:
Create a cleaner management screen for multiple pools, account access, automation settings, and premium features. Keep it visually aligned but less flashy. Make it feel organized and easy to scan.

ANALYTICS AND REPORTING REQUIREMENTS:
- Emphasize trend clarity over raw data density
- Show cause-and-effect between test results, treatment history, and weather
- Include treatment logs, score history, and "what changed" reporting
- Use charts, bands, annotations, and compact summaries that make the analytics feel useful immediately

ANIMATION REQUIREMENTS:
- Animate readiness gauge and hero values
- Reveal insight cards progressively after a test completes
- Use subtle liquid or shimmer behaviors when a pool is stable and in range
- Use chart line draw, chip state transitions, and card expansion animations
- Avoid gimmicky or overly playful motion

USABILITY REQUIREMENTS:
- Make the information architecture easier to scan than the current app
- Reduce friction to key actions like starting a test or reviewing dosage guidance
- Preserve accessibility and generous tap targets
- Make the app feel meaningfully more premium and more useful than the current design

OUTPUT:
Generate six iPhone screens for this concept: Home Dashboard, Guided Test Flow, Test Result Summary, Chemical Detail Analytics, Reporting / Insights, and My Pools / More.
```

---

## Concept 2: PoolBright Calm Lab

Use this as a full Stitch prompt:

```md
Design a second, distinct iPhone app concept for PoolBright called "PoolBright Calm Lab." This direction should still feel premium and modern, but it should be calmer, cleaner, and more focused on step-by-step decision support than on dashboard density. The product is an iOS app for pool testing, chemistry guidance, weather-aware recommendations, and long-term water health reporting.

The current app has solid information but feels visually repetitive, flat, and harder to navigate than it should be. Reimagine it as a refined, high-trust iOS experience that helps a user move from testing to understanding to action with minimal friction.

Overall vibe: clean, quiet, premium lab notebook meets modern Apple utility app. Less dashboard-heavy than the first concept. More editorial spacing, fewer competing cards, stronger focus, and elegant transitions.

DESIGN SYSTEM (REQUIRED):
- Platform: iOS mobile-first, iPhone 16 Pro sized frames
- Visual style: calm water-lab aesthetic with soft light backgrounds, thin layered surfaces, restrained blue gradients, clearer whitespace, fewer simultaneous modules, premium micro-motion
- Palette: use the same PoolBright family: #04112F, #0B2E7A, #1A67FF, #0A7EA4, #00C9A7, #F0F7FA, #FFFFFF, #1A2B3C, #6B8299, #27AE60, #F5A623, #E74C3C
- Typography: SF Pro for interface, SF Mono for measurements and chart values
- Components: clean section dividers, softly rounded cards, understated pills, subtle shadows, minimal glass usage
- Motion: smooth native iOS sliding panels, content fades, count-up metric changes, chart reveal, tasteful haptic-feeling transitions

PAGE STRUCTURE:
1. Home:
Make home simpler and more focused. The page should answer three questions immediately: how is my pool, what should I do next, and what changed recently? Use a strong hero summary, one primary CTA to start a test, and a few compact insight modules rather than a crowded dashboard. Include a small analytics preview with a clear path into deeper reporting.

2. Guided Test Flow:
Design a more elegant, almost ritualized testing experience. Each chemical step should feel focused, spacious, and easy to complete outdoors in bright light. Use bold numeric presentation, tactile selectors, and subtle animation between steps. Make the flow feel more native and more premium than the current screens.

3. Result Summary:
Turn the result screen into a clear decision layer. Show "healthy / attention / urgent" status, the top recommendation, what is already in range, and when to retest. Use visual hierarchy to separate immediate action from supporting explanation.

4. Chemical Detail:
Create a deeply useful chemical detail view with a current value hero, target range explanation, trend chart, recent dosing history, product recommendation section, and clear explanation of why the metric matters. Make the analytics approachable and beautifully organized.

5. Reports:
Design a reporting screen that feels like a premium health app for pool water. Include trend summaries, treatment effectiveness, chemistry balance over time, weather influence, and maintenance cadence. Show this in a cleaner, more editorial layout rather than a dense dashboard. Make the user feel informed, not overwhelmed.

6. More / Pool Management:
Create a polished utility screen for pool switching, account/profile, premium access, automation settings, and system preferences. Keep the hierarchy clear and avoid visual noise.

ANALYTICS EMPHASIS:
- Prioritize explainable trends over dense dashboards
- Show treatment history next to chemistry changes
- Include weather impact reporting in a way that feels understandable
- Surface recommendations and retest cadence based on history, not just current values

ANIMATION EMPHASIS:
- Use animation to guide attention through the test flow
- Subtly animate section transitions and result-state changes
- Use lightweight shimmer or line-draw effects for analytics modules
- Keep motion elegant, restrained, and native

DON'T DO:
- Do not make this look like a fintech dashboard
- Do not bury the analytics
- Do not use generic cards floating on empty white space with no visual identity
- Do not use childish gamification or cartoon-like pool visuals
- Do not make the flow feel like a chatbot

OUTPUT:
Generate six iPhone screens for this concept: Home, Guided Test Flow, Result Summary, Chemical Detail, Reports, and More / Pool Management.
```

---

## Optional Comparison Prompt

If you want Stitch to help compare both directions before refining, use this:

```md
Generate two distinct redesign directions for PoolBright iOS using the attached PoolBright design system. One direction should be "Command Center" with stronger dashboard analytics and more visible live status. The second should be "Calm Lab" with a cleaner, more focused guided-testing and reporting experience. Both directions must preserve PoolBright's blue-teal water brand, improve analytics and reporting visibility, and use premium iOS motion cues.
```
