# iPhone Productization QA Matrix

## Device Policy

- Target device family: `iPhone` only (`TARGETED_DEVICE_FAMILY = "1"`).
- Orientation policy: `Portrait` only on iPhone.
- iPad is not a supported runtime target for launch.

## Orientation Validation

Validate each core flow in portrait:

1. Onboarding and authentication.
2. Home + weather card states.
3. Guided test chat (keyboard open/close).
4. Insights chart + mission card.
5. My Pools create/edit/select flows.

Expected result: no clipped controls, no hidden critical actions, and no horizontal scrolling required.

## Device Matrix

Run manual checks on:

1. iPhone SE (compact width/height stress case)
2. iPhone 16 Pro (primary target)
3. iPhone 16 Pro Max (large-height layout)

For CI simulation, an available iPhone simulator is auto-selected by `scripts/e2e_simulator_smoke.sh`.

## Regression Gate

`scripts/verify_ios_policy.sh` is executed in CI and release gates. Any reintroduction of iPad targeting or iPhone landscape support fails the build.
