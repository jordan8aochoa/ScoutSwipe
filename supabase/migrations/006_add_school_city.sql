-- Add school_city to athlete_profiles
ALTER TABLE athlete_profiles
  ADD COLUMN IF NOT EXISTS school_city TEXT NOT NULL DEFAULT '';
