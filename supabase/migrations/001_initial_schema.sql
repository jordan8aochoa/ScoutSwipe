-- ScoutSwipe Initial Schema
-- Run this in Supabase SQL Editor (Database → SQL Editor → New Query)

-- ─────────────────────────────────────────────────────────────
-- TABLES
-- ─────────────────────────────────────────────────────────────

-- Core user record (linked to auth.users)
CREATE TABLE IF NOT EXISTS users (
  id          UUID PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  email       TEXT NOT NULL,
  role        TEXT NOT NULL CHECK (role IN ('athlete', 'coach')),
  is_active   BOOLEAN DEFAULT true,
  created_at  TIMESTAMPTZ DEFAULT now(),
  updated_at  TIMESTAMPTZ DEFAULT now()
);

-- Athlete profiles
CREATE TABLE IF NOT EXISTS athlete_profiles (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES users ON DELETE CASCADE,
  first_name      TEXT NOT NULL,
  last_name       TEXT NOT NULL,
  sport           TEXT NOT NULL,
  position        TEXT NOT NULL,
  school_name     TEXT NOT NULL,
  school_state    TEXT NOT NULL CHECK (length(school_state) = 2),
  graduation_year INT NOT NULL CHECK (graduation_year BETWEEN 2024 AND 2035),
  height_inches   INT CHECK (height_inches BETWEEN 48 AND 96),
  weight_lbs      INT CHECK (weight_lbs BETWEEN 80 AND 400),
  stats           JSONB DEFAULT '{}',
  profile_image_url TEXT,
  bio             TEXT CHECK (length(bio) <= 160),
  is_published    BOOLEAN DEFAULT false,
  created_at      TIMESTAMPTZ DEFAULT now(),
  updated_at      TIMESTAMPTZ DEFAULT now()
);

-- Highlight videos (1-3 per athlete)
CREATE TABLE IF NOT EXISTS highlight_videos (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  athlete_id       UUID NOT NULL REFERENCES athlete_profiles ON DELETE CASCADE,
  mux_asset_id     TEXT NOT NULL,
  mux_playback_id  TEXT NOT NULL,
  thumbnail_url    TEXT,
  title            TEXT,
  duration_seconds INT,
  sort_order       INT NOT NULL CHECK (sort_order BETWEEN 1 AND 3),
  created_at       TIMESTAMPTZ DEFAULT now(),
  UNIQUE (athlete_id, sort_order)
);

-- Coach profiles
CREATE TABLE IF NOT EXISTS coach_profiles (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES users ON DELETE CASCADE,
  first_name    TEXT NOT NULL,
  last_name     TEXT NOT NULL,
  school_name   TEXT NOT NULL,
  school_state  TEXT NOT NULL CHECK (length(school_state) = 2),
  sport         TEXT NOT NULL,
  title         TEXT,
  email_domain  TEXT NOT NULL,
  is_verified   BOOLEAN DEFAULT false,
  created_at    TIMESTAMPTZ DEFAULT now(),
  updated_at    TIMESTAMPTZ DEFAULT now()
);

-- Swipe actions (coach decisions on athletes)
CREATE TABLE IF NOT EXISTS swipe_actions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id    UUID NOT NULL REFERENCES coach_profiles,
  athlete_id  UUID NOT NULL REFERENCES athlete_profiles,
  action      TEXT NOT NULL CHECK (action IN ('interested', 'pass')),
  created_at  TIMESTAMPTZ DEFAULT now(),
  UNIQUE (coach_id, athlete_id)
);

-- Engagement signals (anonymized — never exposes coach identity to athlete)
CREATE TABLE IF NOT EXISTS engagement_signals (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  athlete_id  UUID NOT NULL REFERENCES athlete_profiles,
  signal_type TEXT NOT NULL CHECK (signal_type IN ('profile_view', 'swipe_right')),
  week_start  DATE NOT NULL,
  count       INT DEFAULT 1,
  UNIQUE (athlete_id, signal_type, week_start)
);

-- ─────────────────────────────────────────────────────────────
-- INDEXES
-- ─────────────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_athlete_profiles_user_id ON athlete_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_athlete_profiles_published ON athlete_profiles(is_published, sport, graduation_year);
CREATE INDEX IF NOT EXISTS idx_athlete_profiles_sport_state ON athlete_profiles(sport, school_state);
CREATE INDEX IF NOT EXISTS idx_highlight_videos_athlete ON highlight_videos(athlete_id);
CREATE INDEX IF NOT EXISTS idx_coach_profiles_user_id ON coach_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_swipe_actions_coach ON swipe_actions(coach_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_swipe_actions_athlete ON swipe_actions(athlete_id);
CREATE INDEX IF NOT EXISTS idx_engagement_signals_athlete ON engagement_signals(athlete_id, week_start DESC);

-- ─────────────────────────────────────────────────────────────
-- UPDATED_AT TRIGGER
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trg_athlete_profiles_updated_at
  BEFORE UPDATE ON athlete_profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trg_coach_profiles_updated_at
  BEFORE UPDATE ON coach_profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ─────────────────────────────────────────────────────────────
-- ROW LEVEL SECURITY
-- ─────────────────────────────────────────────────────────────

ALTER TABLE users               ENABLE ROW LEVEL SECURITY;
ALTER TABLE athlete_profiles    ENABLE ROW LEVEL SECURITY;
ALTER TABLE highlight_videos    ENABLE ROW LEVEL SECURITY;
ALTER TABLE coach_profiles      ENABLE ROW LEVEL SECURITY;
ALTER TABLE swipe_actions       ENABLE ROW LEVEL SECURITY;
ALTER TABLE engagement_signals  ENABLE ROW LEVEL SECURITY;

-- users: can only read/update own record
CREATE POLICY "users_own_record" ON users
  USING (id = auth.uid());

-- athlete_profiles: athletes manage their own; coaches read published ones
CREATE POLICY "athletes_own_profile" ON athlete_profiles
  USING (user_id = auth.uid());

CREATE POLICY "coaches_read_athletes" ON athlete_profiles
  FOR SELECT USING (
    is_published = true AND
    EXISTS (SELECT 1 FROM coach_profiles WHERE user_id = auth.uid() AND is_verified = true)
  );

-- highlight_videos: athletes manage their own; coaches read if athlete is published
CREATE POLICY "athletes_own_videos" ON highlight_videos
  USING (
    athlete_id IN (SELECT id FROM athlete_profiles WHERE user_id = auth.uid())
  );

CREATE POLICY "coaches_read_videos" ON highlight_videos
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM athlete_profiles ap
      WHERE ap.id = athlete_id
        AND ap.is_published = true
        AND EXISTS (SELECT 1 FROM coach_profiles WHERE user_id = auth.uid() AND is_verified = true)
    )
  );

-- coach_profiles: coaches manage their own
CREATE POLICY "coaches_own_profile" ON coach_profiles
  USING (user_id = auth.uid());

-- swipe_actions: coaches can only see/create their own swipe actions
CREATE POLICY "coaches_own_swipes" ON swipe_actions
  USING (coach_id IN (SELECT id FROM coach_profiles WHERE user_id = auth.uid()));

-- engagement_signals: athletes can only see their own aggregated signals
CREATE POLICY "athletes_own_signals" ON engagement_signals
  FOR SELECT USING (
    athlete_id IN (SELECT id FROM athlete_profiles WHERE user_id = auth.uid())
  );

-- Only edge functions (service role) can insert/update engagement signals
CREATE POLICY "service_role_signals" ON engagement_signals
  FOR ALL USING (auth.role() = 'service_role');

-- ─────────────────────────────────────────────────────────────
-- PROFILE COMPLETENESS FUNCTION (used by feed ranking)
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION athlete_completeness_score(ap athlete_profiles)
RETURNS INT AS $$
DECLARE
  score INT := 0;
BEGIN
  -- Basic info (40 pts)
  IF ap.first_name IS NOT NULL AND ap.last_name IS NOT NULL THEN score := score + 10; END IF;
  IF ap.sport IS NOT NULL THEN score := score + 10; END IF;
  IF ap.position IS NOT NULL THEN score := score + 10; END IF;
  IF ap.school_name IS NOT NULL AND ap.school_state IS NOT NULL THEN score := score + 10; END IF;
  -- Physical stats (20 pts)
  IF ap.height_inches IS NOT NULL THEN score := score + 10; END IF;
  IF ap.weight_lbs IS NOT NULL THEN score := score + 10; END IF;
  -- Media (30 pts)
  IF ap.profile_image_url IS NOT NULL THEN score := score + 10; END IF;
  IF EXISTS (SELECT 1 FROM highlight_videos WHERE athlete_id = ap.id) THEN score := score + 20; END IF;
  -- Bio (10 pts)
  IF ap.bio IS NOT NULL AND length(ap.bio) > 20 THEN score := score + 10; END IF;
  RETURN score;
END;
$$ LANGUAGE plpgsql STABLE;
