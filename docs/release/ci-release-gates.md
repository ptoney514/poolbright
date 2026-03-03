# CI + Release Gates

This repository now ships with deterministic gates for merge and release readiness.

## Workflows

- `.github/workflows/ci.yml`
  - `api-typecheck`
  - `ios-policy`
  - `ios-unit-tests`
  - `ios-smoke`
- `.github/workflows/release-gates.yml`
  - `release-preflight`
  - `release-smoke`

## Required Status Checks (Pull Requests)

Configure GitHub branch protection on `main` to require:

1. `api-typecheck`
2. `ios-policy`
3. `ios-unit-tests`
4. `ios-smoke`

These checks gate TypeScript correctness, iPhone-only policy, unit coverage, and simulator smoke behavior.

## Release Policy

`release-gates.yml` runs on:

- Manual trigger (`workflow_dispatch`)
- Version tags (`v*`)

It enforces:

1. API typecheck
2. iOS policy verification
3. Release build preflight (`xcodebuild` Release, no code signing)
4. End-to-end simulator smoke automation

## Manual Release Checklist (Required)

Before App Store submission, complete:

1. `docs/release/observability-production-rollout.md`
2. `docs/release/app-store-connect-privacy-questionnaire-checklist.md`
3. `docs/release/testflight-app-store-submission-package.md`
4. `docs/release/submission-go-no-go-checklist.md`

These steps cover production secret configuration and App Store Connect privacy questionnaire parity, which are not enforceable by CI alone.

## Supporting Scripts

- `scripts/e2e_simulator_smoke.sh`
  - Auto-resolves an available iPhone simulator.
  - Builds with deterministic derived data.
  - Installs/launches app and captures screenshot.
  - Verifies API missing-env behavior remains explicit.
- `scripts/verify_ios_policy.sh`
  - Blocks iPad device-family regressions.
  - Blocks iPhone landscape orientation regressions.
