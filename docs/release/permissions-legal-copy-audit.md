# Permissions + Legal Copy Audit

Last updated: 2026-03-02

Scope: PoolBright iOS app, widget extension, and public legal pages.

## Runtime Permissions Audit

| Capability / permission | Current usage | User prompt behavior | Source paths | Compliance status |
|---|---|---|---|---|
| Notifications (`UNUserNotificationCenter`) | Weather automation reminders and test notifications | Prompted only when user enables automation flows | `PoolBright/PoolBright/Core/Services/WeatherAutomationManager.swift` | Pass |
| Sign in with Apple | Account authentication option | Presented through Apple-auth UI | `PoolBright/PoolBright/Features/Onboarding/SignInView.swift`, `PoolBright/PoolBright/PoolBright.entitlements` | Pass |
| App Groups | Shared widget summary state | No user prompt; entitlement-scoped | `PoolBright/PoolBright/PoolBright.entitlements`, `PoolBright/PoolBrightWidget/PoolBrightWidget.entitlements` | Pass |
| WeatherKit entitlement | Weather-aware guidance | No standalone user prompt (uses provided location fields) | `PoolBright/PoolBright/PoolBright.entitlements`, `PoolBright/PoolBright/Core/Services/WeatherService.swift` | Pass |

## Confirmed Non-Requested Sensitive Permissions

- No camera permission flow (`NSCameraUsageDescription` not required).
- No microphone permission flow (`NSMicrophoneUsageDescription` not required).
- No photo library permission flow (`NSPhotoLibraryUsageDescription` not required).
- No Contacts permission flow.
- No CoreLocation device permission flow (location is user-entered text, then geocoded server-side/API-side).
- No App Tracking Transparency prompt (`NSUserTrackingUsageDescription` not required).

## Legal Copy Surfaces Reviewed

| Surface | Location | Result |
|---|---|---|
| Privacy policy page | `site/privacy/index.html` | Updated with observability vendor references and diagnostic collection language. |
| Terms page | `site/terms/index.html` | Existing launch-safe legal baseline retained. |
| In-app legal links | `PoolBright/PoolBright/Features/Monetization/PremiumPaywallView.swift` | Privacy + Terms links present. |

## Release Gate Recommendation

Before App Store submission:

1. Confirm App Store Connect privacy questionnaire mirrors `docs/release/app-store-privacy-disclosure-map.md`.
2. Complete and archive `docs/release/app-store-connect-privacy-questionnaire-checklist.md` with screenshot evidence.
3. Complete `docs/release/observability-production-rollout.md` smoke checklist after production secret rollout.
4. Verify both manifests are bundled:
   - `PoolBright/PoolBright/PrivacyInfo.xcprivacy`
   - `PoolBright/PoolBrightWidget/PrivacyInfo.xcprivacy`
5. Re-run simulator Release build and smoke test to validate no permission prompt regressions in onboarding/auth/weather automation flows.
