-- Migration 003: Rename coach → scout, add subscriptions
-- Run this in Supabase SQL Editor

-- 1. Update role check constraint on users table
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check
  CHECK (role IN ('athlete', 'scout'));

-- Update any existing 'coach' roles to 'scout'
UPDATE users SET role = 'scout' WHERE role = 'coach';

-- 2. Add subscription_status to users table
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS subscription_status TEXT DEFAULT 'none'
    CHECK (subscription_status IN ('none', 'active', 'expired', 'cancelled'));

-- 3. Rename coach_profiles → scout_profiles
ALTER TABLE coach_profiles RENAME TO scout_profiles;

-- 4. Drop columns scouts no longer need
ALTER TABLE scout_profiles DROP COLUMN IF EXISTS email_domain;
ALTER TABLE scout_profiles DROP COLUMN IF EXISTS is_verified;

-- 5. Drop old RLS policies on scout_profiles
DROP POLICY IF EXISTS "coaches_own_profile" ON scout_profiles;

-- 6. Re-create RLS for scout_profiles
ALTER TABLE scout_profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "scouts_own_profile" ON scout_profiles
  FOR ALL USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- 7. Update get-swipe-feed RLS — coaches → scouts can read published athletes
-- (The edge function handles this, but also update the direct-read policy)
DROP POLICY IF EXISTS "coaches_read_athletes" ON athlete_profiles;

CREATE POLICY "scouts_read_athletes" ON athlete_profiles
  FOR SELECT USING (
    is_published = true AND
    EXISTS (SELECT 1 FROM scout_profiles WHERE user_id = auth.uid())
  );

-- 8. Update swipe_actions policies: coach_id column still exists but now means scout
-- No rename needed since the column name doesn't matter to the app logic,
-- but update policy names for clarity
DROP POLICY IF EXISTS "coaches_own_swipes" ON swipe_actions;

CREATE POLICY "scouts_own_swipes" ON swipe_actions
  FOR ALL USING (
    coach_id IN (SELECT id FROM scout_profiles WHERE user_id = auth.uid())
  )
  WITH CHECK (
    coach_id IN (SELECT id FROM scout_profiles WHERE user_id = auth.uid())
  );

-- 9. Athletes can only publish if subscription is active
-- (Enforced in app logic + edge function, not via RLS to keep it flexible)
