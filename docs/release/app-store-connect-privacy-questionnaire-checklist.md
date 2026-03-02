# App Store Connect Privacy Questionnaire Checklist

Last updated: 2026-03-02

This checklist covers issue #34 and mirrors:

- `docs/release/app-store-privacy-disclosure-map.md`

## Completion Metadata

- Reviewer:
- Date:
- App version/build:

## Tracking Section

- [ ] Tracking is disabled (`NSPrivacyTracking = false`).
- [ ] No tracking domains are configured in App Store Connect.

## Data Types Mirrored

- [ ] Name
- [ ] Email Address
- [ ] User ID
- [ ] Other User Content
- [ ] Precise Location
- [ ] Product Interaction
- [ ] Crash Data
- [ ] Other Diagnostic Data

For each selected data type above, confirm:

- [ ] Linked to user = matches disclosure map.
- [ ] Used for tracking = `No`.
- [ ] Purpose(s) = matches disclosure map.

## Required-Reason API Consistency

- [ ] App target questionnaire/copy aligns with `PoolBright/PoolBright/PrivacyInfo.xcprivacy`.
- [ ] Widget target questionnaire/copy aligns with `PoolBright/PoolBrightWidget/PrivacyInfo.xcprivacy`.
- [ ] Wording aligns with:
  - `site/privacy/index.html`
  - `docs/release/permissions-legal-copy-audit.md`

## Evidence Artifact

Attach screenshots and keep links/paths here:

- [ ] Tracking section screenshot:
- [ ] Data types summary screenshot:
- [ ] Required-reason API section screenshot:
- [ ] Final questionnaire overview screenshot:

## Delta Log

Document mismatches and resolution notes:

- None / N/A:

## Release Preflight Gate

- [ ] This checklist is completed before submission.
- [ ] Any deltas vs. `app-store-privacy-disclosure-map.md` are resolved.
