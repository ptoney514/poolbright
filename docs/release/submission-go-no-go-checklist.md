# Submission Go/No-Go Checklist

Last updated: 2026-03-02

This checklist is the release decision gate for issue #20.

## Release Candidate Metadata

- Version:
- Build:
- Branch/tag:
- Candidate owner:
- Decision meeting date:

## Gate 1: Build + Quality

- [ ] `api-typecheck` passed on release candidate.
- [ ] `ios-policy` passed on release candidate.
- [ ] `ios-unit-tests` passed on release candidate.
- [ ] `ios-smoke` passed on release candidate.
- [ ] Manual launch sanity check passed on physical iPhone.

## Gate 2: Compliance + Privacy

- [ ] `docs/release/permissions-legal-copy-audit.md` reviewed.
- [ ] `docs/release/app-store-connect-privacy-questionnaire-checklist.md` completed.
- [ ] Privacy policy URL/content matches current app behavior.
- [ ] No new sensitive permission prompts were introduced unexpectedly.

## Gate 3: Store Assets + Copy

- [ ] `docs/release/app-store-metadata-template.md` completed.
- [ ] `docs/release/app-store-screenshot-shot-list.md` completed and assets exported.
- [ ] `docs/release/testflight-release-notes-template.md` finalized.
- [ ] App Store "What's New" text finalized and proofread.

## Gate 4: Operational Readiness

- [ ] `docs/release/observability-production-rollout.md` completed for current release environment.
- [ ] Alert routing verified (on-call or monitored channel confirmed).
- [ ] Rollback owner assigned.
- [ ] Rollback steps documented and time-to-rollback estimate confirmed.

## Decision

- [ ] GO: all gates passed.
- [ ] NO-GO: at least one gate failed.

## No-Go Blocking Items

List unresolved blockers if decision is NO-GO:

1. 
2. 

## Approvals

| Role | Name | Decision | Date |
|---|---|---|---|
| Product |  |  |  |
| Engineering |  |  |  |
| QA |  |  |  |
| Operations |  |  |  |

