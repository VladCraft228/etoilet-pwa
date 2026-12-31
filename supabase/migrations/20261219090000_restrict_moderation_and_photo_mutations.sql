-- Review before applying:
-- - The app checks profiles.role = 'admin'.
-- - Public toilet submissions are expected to default to status = 'pending'.
-- - This gates e-toilet mutations while preserving access to other Storage buckets.
-- These guards are restrictive, so existing public-read and pending-submit
-- policies remain in force but cannot grant broader access.

CREATE POLICY e_toilet_toilets_insert_guard
ON public.toilets
AS RESTRICTIVE
FOR INSERT
TO anon, authenticated
WITH CHECK (
    (
        status = 'pending'
        AND (moderator_comment IS NULL OR moderator_comment = '')
    )
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_toilets_update_guard
ON public.toilets
AS RESTRICTIVE
FOR UPDATE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_toilets_delete_guard
ON public.toilets
AS RESTRICTIVE
FOR DELETE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_images_insert_guard
ON public.toilet_images
AS RESTRICTIVE
FOR INSERT
TO anon, authenticated
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.toilets AS t
        WHERE t.id = toilet_images.toilet_id
          AND t.status = 'pending'
    )
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_images_update_guard
ON public.toilet_images
AS RESTRICTIVE
FOR UPDATE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_images_delete_guard
ON public.toilet_images
AS RESTRICTIVE
FOR DELETE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_reports_select_guard
ON public.toilet_reports
AS RESTRICTIVE
FOR SELECT
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_reports_update_guard
ON public.toilet_reports
AS RESTRICTIVE
FOR UPDATE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_reports_delete_guard
ON public.toilet_reports
AS RESTRICTIVE
FOR DELETE
TO anon, authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_photo_update_guard
ON storage.objects
AS RESTRICTIVE
FOR UPDATE
TO anon, authenticated
USING (
    bucket_id <> 'toilet-photos'
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
)
WITH CHECK (
    bucket_id <> 'toilet-photos'
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_photo_delete_guard
ON storage.objects
AS RESTRICTIVE
FOR DELETE
TO anon, authenticated
USING (
    bucket_id <> 'toilet-photos'
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

REVOKE TRUNCATE ON TABLE
    public.profiles,
    public.toilet_images,
    public.toilet_reports,
    public.toilets,
    storage.objects
FROM PUBLIC, anon, authenticated;
