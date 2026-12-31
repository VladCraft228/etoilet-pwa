import { supabase } from '../../supabase'
import { resolveToiletImageUrl } from './imageUrl.ts'

/** Resolve legacy URLs and object paths only within the configured photo bucket. */
export const getThumbnailUrl = (imageReference: string): string => {
    const bucketBaseUrl = supabase.storage.from('toilet-photos').getPublicUrl('').data.publicUrl
    return resolveToiletImageUrl(imageReference, bucketBaseUrl)
}