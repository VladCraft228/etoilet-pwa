-- Check pending rows and storage objects without exposing either table to anon.
CREATE OR REPLACE FUNCTION public.is_pending_toilet_photo(
    _toilet_id uuid,
    _image_path text
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
SET row_security = off
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.toilets AS t
        JOIN storage.objects AS o
          ON o.bucket_id = 'toilet-photos'
         AND o.name = _image_path
        WHERE t.id = _toilet_id
          AND t.status = 'pending'
          AND left(o.name, length(_toilet_id::text) + 1) = _toilet_id::text || '_'
    );
$function$;

ALTER FUNCTION public.is_pending_toilet_photo(uuid, text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_pending_toilet_photo(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_pending_toilet_photo(uuid, text) TO anon, authenticated;

GRANT INSERT (id)
ON TABLE public.toilets
TO anon, authenticated;

REVOKE SELECT
ON TABLE public.toilets
FROM anon;

GRANT SELECT (
    id,
    created_at,
    type,
    status,
    latitude,
    longitude,
    address,
    work_hours,
    price,
    stalls_count,
    urinals_count,
    has_wheelchair_accessible,
    is_lock_broken,
    has_washbasin,
    location_hint
)
ON TABLE public.toilets
TO anon;

CREATE POLICY e_toilet_toilets_select_anon_guard
ON public.toilets
AS RESTRICTIVE
FOR SELECT
TO anon
USING (status = 'approved');

CREATE POLICY e_toilet_toilets_select_authenticated_guard
ON public.toilets
AS RESTRICTIVE
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

CREATE POLICY e_toilet_images_select_anon_guard
ON public.toilet_images
AS RESTRICTIVE
FOR SELECT
TO anon
USING (
    EXISTS (
        SELECT 1
        FROM public.toilets AS t
        WHERE t.id = toilet_images.toilet_id
          AND t.status = 'approved'
    )
);

CREATE POLICY e_toilet_images_select_authenticated_guard
ON public.toilet_images
AS RESTRICTIVE
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);

DROP POLICY IF EXISTS toilet_images_insert_policy
ON public.toilet_images;

DROP POLICY IF EXISTS e_toilet_images_insert_anon_guard
ON public.toilet_images;

DROP POLICY IF EXISTS e_toilet_images_insert_authenticated_guard
ON public.toilet_images;

CREATE POLICY e_toilet_images_insert_anon_policy
ON public.toilet_images
FOR INSERT
TO anon
WITH CHECK (
    public.is_pending_toilet_photo(toilet_id, image_url)
);

CREATE POLICY e_toilet_images_insert_authenticated_policy
ON public.toilet_images
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_pending_toilet_photo(toilet_id, image_url)
    OR EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'admin'
    )
);
