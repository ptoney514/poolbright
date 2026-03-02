# Accessibility Baseline (P0)

## Scope

Baseline accessibility support across core flows:

1. Main navigation and tab controls
2. Home dashboard
3. Guided test chat
4. Insights
5. My Pools
6. Onboarding/auth flows

## Implemented Baseline

- VoiceOver:
  - Added labels/values/hints for key controls and cards.
  - Combined grouped UI into coherent announcements where appropriate.
  - Added explicit onboarding form field labels/hints and option-card selected-state announcements.
- Dynamic Type:
  - Theme typography moved to text-style based fonts (`Font.TextStyle`) for scaling.
  - Replaced key fixed-size headlines in core screens.
  - Updated onboarding hero headline to text-style typography for better accessibility size scaling.
- Reduce Motion:
  - Motion-sensitive transitions/animations now respect `accessibilityReduceMotion`.
  - Repeating symbol effects are disabled when reduce-motion is enabled.
  - Shared staggered reveal/progress indicator animations now disable animation when reduce-motion is enabled.

## Manual Audit Checklist

1. Enable VoiceOver and verify tab switching, quick actions, and card summaries are understandable.
2. Increase Dynamic Type to the largest accessibility sizes and verify no critical action becomes unreachable.
3. Enable Reduce Motion and verify no repeating or large transition animation remains in core flows.
4. Enable higher-contrast display mode and verify text/action readability on all primary cards.

## Known Follow-up

- Additional targeted pass recommended for secondary/detail views (history detail, paywall internals, and editor subforms).
