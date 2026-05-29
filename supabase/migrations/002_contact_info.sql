-- Migration 002: Add contact_info to athlete_profiles
-- Run this in Supabase SQL Editor

ALTER TABLE athlete_profiles
  ADD COLUMN IF NOT EXISTS contact_info JSONB DEFAULT '{}';

-- contact_info shape:
-- {
--   "instagram": "@handle",
--   "twitter": "@handle",
--   "tiktok": "@handle",
--   "facebook": "url or name",
--   "email": "athlete@email.com",
--   "athletic_dept_phone": "555-123-4567"
-- }
-- All fields are optional.
