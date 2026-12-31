-- Limit Data API roles to operations used by the application.
-- RLS policies remain responsible for row-level and admin-role restrictions.
REVOKE ALL PRIVILEGES ON TABLE
    public.profiles,
    public.toilets,
    public.toilet_images,
    public.toilet_reports
FROM anon, authenticated;

GRANT SELECT (id, role)
ON TABLE public.profiles
TO authenticated;

GRANT SELECT
ON TABLE public.toilets
TO anon, authenticated;

GRANT INSERT (
    type,
    latitude,
    longitude,
    has_washbasin,
    location_hint,
    has_wheelchair_accessible,
    price,
    work_hours,
    stalls_count,
    urinals_count,
    is_lock_broken
)
ON TABLE public.toilets
TO anon, authenticated;

GRANT UPDATE (
    status,
    type,
    address,
    work_hours,
    price,
    stalls_count,
    urinals_count,
    has_wheelchair_accessible,
    is_lock_broken,
    has_washbasin,
    location_hint,
    moderator_comment,
    latitude,
    longitude
)
ON TABLE public.toilets
TO authenticated;

GRANT DELETE
ON TABLE public.toilets
TO authenticated;

GRANT SELECT
ON TABLE public.toilet_images
TO anon, authenticated;

GRANT INSERT (toilet_id, image_url)
ON TABLE public.toilet_images
TO anon, authenticated;

GRANT UPDATE (image_url)
ON TABLE public.toilet_images
TO authenticated;

GRANT SELECT
ON TABLE public.toilet_reports
TO authenticated;

GRANT INSERT (toilet_id, reasons, comment)
ON TABLE public.toilet_reports
TO anon, authenticated;

GRANT UPDATE (status)
ON TABLE public.toilet_reports
TO authenticated;
