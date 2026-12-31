DROP POLICY IF EXISTS e_toilet_toilets_insert_guard
ON public.toilets;

CREATE POLICY e_toilet_toilets_insert_anon_guard
ON public.toilets
AS RESTRICTIVE
FOR INSERT
TO anon
WITH CHECK (
    status = 'pending'
    AND (moderator_comment IS NULL OR moderator_comment = '')
);

CREATE POLICY e_toilet_toilets_insert_authenticated_guard
ON public.toilets
AS RESTRICTIVE
FOR INSERT
TO authenticated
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

DROP POLICY IF EXISTS e_toilet_images_insert_guard
ON public.toilet_images;

CREATE POLICY e_toilet_images_insert_anon_guard
ON public.toilet_images
AS RESTRICTIVE
FOR INSERT
TO anon
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.toilets AS t
        WHERE t.id = toilet_images.toilet_id
    )
);

CREATE POLICY e_toilet_images_insert_authenticated_guard
ON public.toilet_images
AS RESTRICTIVE
FOR INSERT
TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.toilets AS t
        WHERE t.id = toilet_images.toilet_id
    )
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);
