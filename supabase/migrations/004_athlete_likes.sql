-- Athlete-to-athlete likes (social, not recruitment)
CREATE TABLE athlete_likes (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  liker_id    UUID NOT NULL REFERENCES athlete_profiles ON DELETE CASCADE,
  liked_id    UUID NOT NULL REFERENCES athlete_profiles ON DELETE CASCADE,
  created_at  TIMESTAMPTZ DEFAULT now(),
  UNIQUE (liker_id, liked_id),
  CHECK (liker_id <> liked_id)
);

ALTER TABLE athlete_likes ENABLE ROW LEVEL SECURITY;

-- Athletes can read/write their own outgoing likes
CREATE POLICY "athletes_own_likes" ON athlete_likes
  USING (liker_id IN (SELECT id FROM athlete_profiles WHERE user_id = auth.uid()));

-- Athletes can see how many likes their profile received (aggregate only via function)
-- Direct row access is intentionally blocked for privacy
