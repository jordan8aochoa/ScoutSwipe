-- Migration 011: Reports table + age gate on users table

-- Reports table for flagged content
CREATE TABLE IF NOT EXISTS reports (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID REFERENCES auth.users ON DELETE SET NULL,
  athlete_id  UUID NOT NULL REFERENCES athlete_profiles ON DELETE CASCADE,
  reason      TEXT NOT NULL,
  details     TEXT,
  status      TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'resolved', 'dismissed')),
  created_at  TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

-- Authenticated users can insert reports
CREATE POLICY "users_can_report" ON reports
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- Users can see their own reports (for deduplication in future)
CREATE POLICY "users_own_reports" ON reports
  FOR SELECT USING (reporter_id = auth.uid());

-- Age verification flag on users table
ALTER TABLE users ADD COLUMN IF NOT EXISTS age_verified BOOLEAN DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS terms_accepted_at TIMESTAMPTZ;
