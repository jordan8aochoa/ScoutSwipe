-- Priority subscription for athletes ($4.99/month)
-- Managed by RevenueCat webhook — never set manually

ALTER TABLE athlete_profiles
  ADD COLUMN IF NOT EXISTS is_priority BOOLEAN NOT NULL DEFAULT false;

-- Index so the feed can order priority athletes first efficiently
CREATE INDEX IF NOT EXISTS idx_athlete_profiles_priority
  ON athlete_profiles (is_priority DESC, created_at DESC)
  WHERE is_published = true;
