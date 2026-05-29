-- Add preview_start_seconds to highlight_videos
-- Athletes can choose which moment their 60-second swipe preview starts from
ALTER TABLE highlight_videos
  ADD COLUMN IF NOT EXISTS preview_start_seconds INT NOT NULL DEFAULT 0;
