# PoolBright — TestFlight Checklist

## Before You Start (15 min)

- [ ] Apple Developer account active ($99/yr) — you need this for TestFlight
- [ ] Xcode 16+ installed and updated
- [ ] Claude Code installed (`npm install -g @anthropic-ai/claude-code`)
- [ ] Create project directory: `mkdir -p ~/Developer/PoolBright && cd ~/Developer/PoolBright`
- [ ] Copy UX Pilot export: `cp -r ~/Downloads/uxpilot-export-1771270126938 ./design-reference`

## Phase 1: Scaffold + Demo (Weekend Target)

### Step 1: Generate the scaffold (30 min)
```bash
cd ~/Developer/PoolBright
claude
# Paste the scaffold prompt from pool-ai-claude-code-prompt.md
```

- [ ] Claude Code generates the full project structure
- [ ] Open in Xcode: `xcodegen generate && open PoolBright.xcodeproj`
- [ ] Build succeeds (⌘B) with no errors
- [ ] Runs in simulator

### Step 2: Match the UX Pilot designs (2-4 hours)
- [ ] Open your UX Pilot export images side-by-side with Xcode
- [ ] Tune `Theme.swift` colors to match designs exactly
- [ ] Adjust spacing, border radius, font sizes to match
- [ ] Get the Home dashboard looking right
- [ ] Get the guided chat flow feeling right
- [ ] Get the History chart rendering
- [ ] Get the Pool Profile matching

### Step 3: Wire up the DosageEngine (1-2 hours)
- [ ] DosageEngine.calculate() returns correct dosages for test scenarios
- [ ] Run the unit tests: all pass
- [ ] Recommendation card in chat flow uses REAL engine output
- [ ] Test with edge cases: FC=0, pH=8.5, high CYA

### Step 4: Polish the demo (1-2 hours)
- [ ] Onboarding flow works end to end
- [ ] Tab navigation smooth between all 4 tabs
- [ ] Mock data populated — feels like a real user's pool
- [ ] Status badges show correct colors (Good/Attention/Urgent)
- [ ] Pull-to-refresh works on History
- [ ] Empty states look good (new user, no readings)
- [ ] Dark mode looks acceptable (doesn't have to be perfect for demo)

### Step 5: TestFlight (30-45 min)

**In App Store Connect (appstoreconnect.apple.com):**
- [ ] Create new app: "PoolBright"
- [ ] Bundle ID: com.poolbright.app
- [ ] Set up at least one tester group

**In Xcode:**
- [ ] Set your Team in Signing & Capabilities
- [ ] Set version to 0.1.0, build 1
- [ ] Select "Any iOS Device (arm64)" as build target
- [ ] Product → Archive
- [ ] When archive completes → Distribute App → TestFlight & App Store → Upload
- [ ] Wait for processing (usually 15-30 min)

**Back in App Store Connect:**
- [ ] Build appears under TestFlight tab
- [ ] Add compliance info (no encryption = simple answer)
- [ ] Add to tester group
- [ ] Install on your phone via TestFlight app

## What the Demo Should Show

When someone opens the TestFlight build, they should experience:

1. **Onboarding** — pick pool size, type, sanitizer, location (4 taps)
2. **Home dashboard** — see their pool status at a glance with mock data
3. **Tap "Add New Reading"** → guided chat asks for FC, pH, optional TA/CYA
4. **Type numbers** → AI gives a recommendation card with real dosage math
5. **History tab** — trend chart + past readings list
6. **Pool tab** — their pool's profile and stats

The dosage calculations should be REAL (from the engine). The conversational text can be templated. The data is mock but realistic. It should feel like a finished app.

## Common TestFlight Gotchas

| Problem | Fix |
|---|---|
| "No signing certificate" | Xcode → Settings → Accounts → manage certificates |
| Archive grayed out | Make sure build target is "Any iOS Device" not a simulator |
| Upload fails on "missing compliance" | Add export compliance in App Store Connect after upload |
| Build stuck in "Processing" | Wait 30 min, sometimes it's slow. Check email for errors. |
| App crashes on launch | Check that mock data init isn't failing — test on a real device before archiving |
| Widget doesn't show | Widgets need their own target with matching version number |
