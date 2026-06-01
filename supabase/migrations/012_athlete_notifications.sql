-- athlete_notifications
-- Stores interest notifications for athletes (school-level, no coach identity exposed).
-- Inserted automatically by trigger when a coach swipes "interested".

CREATE TABLE athlete_notifications (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  athlete_id   UUID NOT NULL REFERENCES athlete_profiles ON DELETE CASCADE,
  type         TEXT NOT NULL DEFAULT 'coach_interest',
  school_name  TEXT NOT NULL,
  school_state TEXT NOT NULL,
  sport        TEXT NOT NULL,
  week_start   DATE NOT NULL,  -- truncated to Monday of the week (privacy)
  created_at   TIMESTAMPTZ DEFAULT now()
);

-- RLS: athletes can only read their own notifications
ALTER TABLE athlete_notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "athletes_own_notifications" ON athlete_notifications
  FOR SELECT USING (
    athlete_id IN (SELECT id FROM athlete_profiles WHERE user_id = auth.uid())
  );

-- Trigger function: fires after a swipe_action INSERT with action = 'interested'
CREATE OR REPLACE FUNCTION fn_notify_athlete_on_interest()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_school_name  TEXT;
  v_school_state TEXT;
  v_sport        TEXT;
BEGIN
  IF NEW.action = 'interested' THEN
    SELECT school_name, school_state, sport
      INTO v_school_name, v_school_state, v_sport
      FROM scout_profiles
     WHERE id = NEW.coach_id;

    IF v_school_name IS NOT NULL THEN
      INSERT INTO athlete_notifications
        (athlete_id, type, school_name, school_state, sport, week_start)
      VALUES (
        NEW.athlete_id,
        'coach_interest',
        v_school_name,
        v_school_state,
        v_sport,
        date_trunc('week', NOW())::DATE
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_athlete_on_interest
  AFTER INSERT ON swipe_actions
  FOR EACH ROW
  EXECUTE FUNCTION fn_notify_athlete_on_interest();
