# PoolBright Development Guide

## Phase 1: Demo (TestFlight)
- [ ] Xcode project setup
- [ ] All 4 tabs functional with mock data
- [ ] Onboarding flow (4 steps)
- [ ] Guided chat test input with real DosageEngine results
- [ ] History with trend chart
- [ ] Pool profile
- [ ] Widget extension
- [ ] Dark mode pass
- [ ] Archive and upload to TestFlight

## Phase 2: Backend Connection
- [ ] Neon DB schema
- [ ] Hono API on Cloudflare Workers
- [ ] Apple Sign In / email auth
- [ ] Real API calls from iOS
- [ ] Offline sync with MutationRecord queue
- [x] PostHog analytics events
- [x] Sentry error monitoring

## Backend Local Setup (API)
```bash
cd api
cp .dev.vars.example .dev.vars
# Fill DATABASE_URL + JWT_SECRET (and other values as needed)
npm install
npm run dev
```

### Tester Invite Code
- The API now supports a complimentary-access redeem endpoint for support/tester use.
- Default shared code: `424242`
- To override it in Cloudflare, run `wrangler secret put MANUAL_COMP_REDEEM_CODE` from `/api`.
- Optional reason label: set `MANUAL_COMP_REDEEM_REASON` in `api/wrangler.toml`.

## Phase 3: AI Layer
- [ ] Server-side rules engine
- [ ] LLM integration with system prompt
- [ ] RAG knowledge base (pgvector)
- [ ] WeatherKit integration
- [ ] Smart notifications
- [ ] Photo analysis (future)

## Running Tests
```bash
xcodebuild test -scheme PoolBright -destination 'platform=iOS Simulator,name=iPhone 15 Pro'
```

## TestFlight Deployment
1. Product → Archive
2. Distribute App → App Store Connect
3. TestFlight → Add testers

## Xcode Project Setup

Since source files are generated outside Xcode, follow these steps to wire everything up:

1. Open `PoolBright.xcodeproj`
2. Select the PoolBright target → right-click the PoolBright group → **Add Files to "PoolBright"**
3. Add all folders: `App`, `Core`, `Features`, `SharedComponents`, `MockData`
4. Check **"Create groups"** and **"Add to target: PoolBright"**
5. Add PoolBrightTests files to the **PoolBrightTests** target
6. For the Widget: **File → New → Target → Widget Extension** → name it "PoolBrightWidget"
7. Replace the generated widget source files with those in `PoolBrightWidget/`
8. Set minimum deployment target: **iOS 17.0**
9. Add **App Groups** capability to both targets: `group.com.poolbright.shared`
