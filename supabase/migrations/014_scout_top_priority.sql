-- Add is_priority flag to swipe_actions so scouts can mark top prospects
ALTER TABLE swipe_actions
  ADD COLUMN IF NOT EXISTS is_priority BOOLEAN NOT NULL DEFAULT false;

-- Index for fast priority lookups per coach
CREATE INDEX IF NOT EXISTS idx_swipe_actions_priority
  ON swipe_actions (coach_id, is_priority)
  WHERE is_priority = true;
