-- Add save_count to athlete_profiles for badge system
ALTER TABLE athlete_profiles
  ADD COLUMN IF NOT EXISTS save_count INT NOT NULL DEFAULT 0;

-- RPC to atomically increment save_count
CREATE OR REPLACE FUNCTION increment_save_count(p_athlete_id UUID)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE athlete_profiles
  SET save_count = save_count + 1
  WHERE id = p_athlete_id;
END;
$$;
