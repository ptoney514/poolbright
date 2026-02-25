-- Phase 2 security hardening:
-- 1) Receipt-backed App Store entitlement fields
-- 2) Refresh token rotation persistence
-- 3) Access-token revocation blocklist

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS app_store_original_transaction_id text,
  ADD COLUMN IF NOT EXISTS app_store_product_id text,
  ADD COLUMN IF NOT EXISTS app_store_expires_at timestamptz,
  ADD COLUMN IF NOT EXISTS app_store_environment text,
  ADD COLUMN IF NOT EXISTS app_store_last_verified_at timestamptz;

CREATE TABLE IF NOT EXISTS refresh_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  replaced_by_token_hash text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_expires_at ON refresh_tokens(expires_at);

CREATE TABLE IF NOT EXISTS revoked_access_tokens (
  jti text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_revoked_access_tokens_user_id ON revoked_access_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_revoked_access_tokens_expires_at ON revoked_access_tokens(expires_at);
