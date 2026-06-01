-- Create public avatars storage bucket for athlete profile photos
-- Run this in the Supabase SQL editor (storage API, not standard SQL):
--
--   In Supabase Dashboard → Storage → New Bucket:
--     Name: avatars
--     Public: YES  (so profile images load without auth tokens)
--
-- Then add these storage policies in Dashboard → Storage → avatars → Policies:

-- Allow authenticated athletes to upload/update their own avatar
-- Policy name: "Athletes can upload own avatar"
-- Operation: INSERT, UPDATE
-- Expression: (auth.uid()::text = name)
--   (file path is {userId}.jpg, so name matches auth.uid())

-- Allow anyone to read avatars (public bucket handles this automatically)

-- SQL equivalent (if using supabase CLI):
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Athletes upload own avatar"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = split_part(name, '.', 1));

CREATE POLICY "Athletes update own avatar"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'avatars' AND auth.uid()::text = split_part(name, '.', 1));

CREATE POLICY "Anyone can view avatars"
ON storage.objects FOR SELECT
USING (bucket_id = 'avatars');
