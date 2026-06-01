-- Performance indexes for ScoutSwipe
-- Safe to run multiple times (IF NOT EXISTS)

-- Speeds up swipe feed queries (sport + published filter + grad year sort)
CREATE INDEX IF NOT EXISTS idx_athlete_profiles_feed
  ON athlete_profiles (sport, is_published, graduation_year);

-- Speeds up excluding already-seen athletes per coach
CREATE INDEX IF NOT EXISTS idx_swipe_actions_coach
  ON swipe_actions (coach_id, athlete_id);

-- Speeds up athlete Activity dashboard (weekly signal lookup)
CREATE INDEX IF NOT EXISTS idx_engagement_athlete
  ON engagement_signals (athlete_id, signal_type, week_start);
