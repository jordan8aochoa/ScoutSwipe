-- Add notes column to swipe_actions (scout private notes on saved athletes)
ALTER TABLE swipe_actions ADD COLUMN IF NOT EXISTS notes TEXT;

-- pg_cron: run weekly-digest every Monday at 9:00 AM UTC
-- Requires pg_cron extension to be enabled in Supabase dashboard:
--   Database → Extensions → pg_cron → Enable
-- Also requires pg_net for HTTP calls from cron.
--
-- To enable after running this migration:
--   1. Go to Supabase Dashboard → Database → Extensions
--   2. Enable "pg_cron" and "pg_net"
--   3. Then run the SELECT cron.schedule line below manually in the SQL editor.
--
-- Schedule: '0 9 * * 1' = 9:00 AM UTC every Monday

SELECT cron.schedule(
  'weekly-athlete-digest',
  '0 9 * * 1',
  $$
  SELECT net.http_post(
    url := current_setting('app.supabase_url') || '/functions/v1/weekly-digest',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || current_setting('app.service_role_key')
    ),
    body := '{}'::jsonb
  );
  $$
);
