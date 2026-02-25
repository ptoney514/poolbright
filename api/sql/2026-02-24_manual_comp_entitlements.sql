-- Adds complimentary entitlement fields used by /auth/entitlements.
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS manual_comp boolean NOT NULL DEFAULT false;

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS manual_comp_reason text;

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS manual_comp_expires_at timestamptz;
