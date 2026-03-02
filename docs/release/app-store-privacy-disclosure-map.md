# App Store Privacy Disclosure Map

Last updated: 2026-03-02

This document maps PoolBright data handling to App Store Connect privacy disclosures and the in-bundle privacy manifests.

## Tracking Declaration

- `NSPrivacyTracking`: `false`
- No cross-app tracking domains declared.

## Data Collection + Use Matrix

| App Store data type | Manifest key | Linked to user | Used for tracking | Purpose(s) | Primary source paths |
|---|---|---|---|---|---|
| Name | `NSPrivacyCollectedDataTypeName` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Services/AuthManager.swift`, `api/src/routes/auth.ts` |
| Email address | `NSPrivacyCollectedDataTypeEmailAddress` | Yes | No | App functionality | `PoolBright/PoolBright/Features/Onboarding/SignInView.swift`, `api/src/routes/auth.ts` |
| User ID / account ID | `NSPrivacyCollectedDataTypeUserID` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Services/AuthManager.swift`, `api/src/routes/auth.ts` |
| Other user content (pool profiles, readings, notes, treatment mission data) | `NSPrivacyCollectedDataTypeOtherUserContent` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Models`, `api/src/routes/pools.ts`, `api/src/routes/readings.ts` |
| Precise location (user-entered location resolved to lat/lon) | `NSPrivacyCollectedDataTypePreciseLocation` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Services/GeocodingService.swift`, `PoolBright/PoolBright/Features/Onboarding/OnboardingViewModel.swift` |
| Product interaction (funnel events, app usage events) | `NSPrivacyCollectedDataTypeProductInteraction` | Yes | No | Analytics | `PoolBright/PoolBright/Core/Services/ObservabilityService.swift` |
| Crash data | `NSPrivacyCollectedDataTypeCrashData` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Services/ObservabilityService.swift` |
| Other diagnostic data (API failures, sync failures, error context) | `NSPrivacyCollectedDataTypeOtherDiagnosticData` | Yes | No | App functionality | `PoolBright/PoolBright/Core/Services/APIClient.swift`, `PoolBright/PoolBright/Core/Services/SyncManager.swift`, `api/src/lib/observability.ts` |

## Required-Reason API Declarations

### App target (`PoolBright/PoolBright/PrivacyInfo.xcprivacy`)

- Category: `NSPrivacyAccessedAPICategoryUserDefaults`
- Reasons:
  - `CA92.1` (app-scoped defaults)
  - `1C8F.1` (App Group defaults for app + widget shared state)

### Widget target (`PoolBright/PoolBrightWidget/PrivacyInfo.xcprivacy`)

- Category: `NSPrivacyAccessedAPICategoryUserDefaults`
- Reason:
  - `1C8F.1` (App Group defaults access from widget extension)

## Third-Party Processors (Operational)

- PostHog: product analytics ingestion
- Sentry: crash/error observability
- Cloudflare Workers + Neon + Resend: API/runtime/database/email processing

These processors are reflected in privacy policy language and should be mirrored in App Store Connect disclosures.
