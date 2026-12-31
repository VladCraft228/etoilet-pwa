-- Recreate the e-toilet public photo bucket for a fresh staging project.
-- The public flag and upload limits match the supplied production settings.
INSERT INTO storage.buckets (
    id,
    name,
    public,
    file_size_limit,
    allowed_mime_types
)
VALUES (
    'toilet-photos',
    'toilet-photos',
    true,
    5242880,
    ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- Public submissions may upload photos. Row-level guards from the preceding
-- migration still restrict updates and deletes in this bucket to admins.
CREATE POLICY e_toilet_photos_insert
ON storage.objects
FOR INSERT
TO anon, authenticated
WITH CHECK (bucket_id = 'toilet-photos');

CREATE POLICY e_toilet_photos_select
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'toilet-photos');

CREATE POLICY e_toilet_photos_update
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'toilet-photos')
WITH CHECK (bucket_id = 'toilet-photos');

CREATE POLICY e_toilet_photos_delete
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'toilet-photos');

-- The baseline dump grants broad defaults to anon/authenticated. Keep those
-- roles from inheriting access to future public-schema objects by default.
REVOKE ALL ON FUNCTION public.handle_new_user() FROM anon, authenticated;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE ALL ON TABLES FROM anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE ALL ON FUNCTIONS FROM anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
    REVOKE ALL ON SEQUENCES FROM anon, authenticated;
