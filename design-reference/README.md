# Design Reference

## UX Pilot Design → Swift View Mapping

| UX Pilot Screen File | Swift View | Tab/Flow |
|---|---|---|
| 1-Pool AI - Onboarding — Pool Si.html | PoolSizeStepView.swift | Onboarding |
| 2-Pool AI - Onboarding — Pool Ty.html | PoolTypeStepView.swift | Onboarding |
| 3-change screen to mobile.html | SanitizerStepView.swift | Onboarding |
| 4-Pool AI - Onboarding Complete.html | OnboardingCompleteView.swift | Onboarding |
| 5-Pool AI - Home/ | HomeView.swift | Home Tab |
| 6-Pool AI - Guided Test Input.html | TestFlowView.swift | Test Tab |
| 7-Pool AI - Reading History.html | HistoryView.swift | History Tab |
| 8-Pool AI - Reading Detail.html | ReadingDetailView.swift | History (push) |
| 9-change screen to mobile.html | PoolProfileView.swift | Pool Tab |
| 10-change screen to mobile.html | (Alternate mobile layout ref) | — |
| 11-Pool AI - Onboarding — Locatio.html | LocationStepView.swift | Onboarding |

## Color Token Mapping

All colors from UX Pilot designs are defined in `Theme.swift`:

- Pool Teal (#0A7EA4) → `Theme.Colors.poolTeal`
- Accent Green (#00C9A7) → `Theme.Colors.accent`
- Success (#27AE60) → `Theme.Colors.success`
- Warning (#F5A623) → `Theme.Colors.warning`
- Error (#E74C3C) → `Theme.Colors.error`
- Background (#F0F7FA) → `Theme.Colors.background`
- Text Primary (#1A2B3C) → `Theme.Colors.textPrimary`
- Text Secondary (#6B8299) → `Theme.Colors.textSecondary`
