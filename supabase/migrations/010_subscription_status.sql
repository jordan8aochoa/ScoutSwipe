-- Add subscription_status to users table for base plan tracking
-- Managed by RevenueCat webhook — never set manually

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS subscription_status TEXT NOT NULL DEFAULT 'none'
  CHECK (subscription_status IN ('none', 'active', 'expired', 'cancelled'));

-- Index for quick subscription checks
CREATE INDEX IF NOT EXISTS idx_users_subscription
  ON users (subscription_status)
  WHERE role = 'athlete';
