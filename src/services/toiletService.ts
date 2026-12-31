import { supabase } from '../supabase'

// randomUUID is unavailable on the app's non-secure LAN development URL.
const createToiletId = (): string => {
    const bytes = crypto.getRandomValues(new Uint8Array(16))
    bytes[6] = (bytes[6] & 0x0f) | 0x40
    bytes[8] = (bytes[8] & 0x3f) | 0x80

    const hex = Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('')
    return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`
}

export const toiletService = {
    async addToilet(formData: any) {
        const toiletId = createToiletId()
        let uploadedImagePath: string | null = null

        // 1. Завантажуємо фото в Storage прямо в корінь бакета
        if (formData.imageFile) {
            const fileExt = formData.imageFile.name.split('.').pop() || 'jpeg'
            const timestamp = Date.now()

            const uploadPath = `${toiletId}_${timestamp}_toilet.${fileExt}`

            const { error: uploadError } = await supabase.storage
                .from('toilet-photos')
                .upload(uploadPath, formData.imageFile)

            if (uploadError) throw new Error('Не вдалося завантажити фотографію у сховище.')

            uploadedImagePath = uploadPath
        }

        // 2. Формуємо дані для таблиці toilets
        const toiletData = {
            id: toiletId,
            type: formData.type,
            latitude: formData.coords[0],
            longitude: formData.coords[1],
            has_washbasin: formData.has_washbasin,
            location_hint: formData.location_hint,
            has_wheelchair_accessible: formData.type === 'public' ? formData.has_wheelchair_accessible : false,
            price: formData.type === 'public' ? formData.price : 0,
            work_hours: formData.type === 'public' ? formData.work_hours : null,
            stalls_count: formData.type === 'public' ? formData.stalls_count : null,
            urinals_count: formData.type === 'public' ? formData.urinals_count : 0,
            is_lock_broken: formData.type === 'bio' ? formData.is_lock_broken : false,
        }

        // 3. Записуємо туалет
        const { error: toiletError } = await supabase
            .from('toilets')
            .insert(toiletData)

        if (toiletError) throw toiletError

        // 4. Записуємо фото в таблицю toilet_images
        if (uploadedImagePath) {
            const { error: imageError } = await supabase
                .from('toilet_images')
                .insert({
                    toilet_id: toiletId,
                    image_url: uploadedImagePath
                })

            if (imageError) {
                console.error('Помилка запису в toilet_images:', imageError)
            }
        }

        return { id: toiletId }
    },

    async fetchApprovedToilets() {
        const { data, error } = await supabase
            .from('toilets')
            .select(`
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
                location_hint,
                toilet_images (
                  image_url
                )
            `)
            .eq('status', 'approved')

        if (error) throw error
        return data
    },

    async fetchPendingToilets() {
        const { data, error } = await supabase
            .from('toilets')
            .select(`
                *,
                toilet_images (
                  image_url
                )
            `)
            .eq('status', 'pending')
            .order('created_at', { ascending: true })

        if (error) throw error
        return data
    },

    async updateToiletStatus(id: string, status: 'approved' | 'pending' | 'rejected') {
        const { data, error } = await supabase
            .from('toilets')
            .update({ status })
            .eq('id', id)
            .select()
            .single()

        if (error) throw error
        return data
    },

    async updateToiletData(id: string, updates: any) {
        const { data, error } = await supabase
            .from('toilets')
            .update(updates)
            .eq('id', id)
            .select()
            .single()

        if (error) throw new Error(error.message)
        return data
    },

    async updateToiletCoordinates(id: string, latitude: number, longitude: number) {
        const { data, error } = await supabase
            .from('toilets')
            .update({ latitude, longitude })
            .eq('id', id)

        if (error) throw error
        return data
    },

    // Оновлення фото модератором (теж у корінь бакета)
    async updateToiletImage(toiletId: string, imageFile: File) {
        // Оскільки в компоненті ми вже згенерували чисте ім'я файлу на кшталт `id_timestamp.ext`
        // використовуємо прямо його, щоб не плодити випадкові ранд-рядки
        const fileName = imageFile.name

        // 1. Завантажуємо в корінь бакета
        const { error: uploadError } = await supabase.storage
            .from('toilet-photos')
            .upload(fileName, imageFile)

        if (uploadError) throw new Error(`Помилка завантаження: ${uploadError.message}`)

        // 2. Отримуємо публічне посилання
        const { data: publicUrlData } = supabase.storage
            .from('toilet-photos')
            .getPublicUrl(fileName)

        const newImagePath = fileName

        // 3. Зберігаємо посилання в БД
        const { data: existingImages } = await supabase
            .from('toilet_images')
            .select('id')
            .eq('toilet_id', toiletId)

        if (existingImages && existingImages.length > 0) {
            await supabase.from('toilet_images').update({ image_url: newImagePath }).eq('id', existingImages[0].id)
        } else {
            await supabase.from('toilet_images').insert({ toilet_id: toiletId, image_url: newImagePath })
        }

        return publicUrlData.publicUrl
    },

    async deleteToilet(id: string, imageUrls: string[] = []) {
        if (imageUrls.length > 0) {
            const filesToRemove = imageUrls
                .map(url => {
                    if (!url) return null;
                    const cleanUrl = url.split('?')[0];
                    const parts = cleanUrl.split('/toilet-photos/');
                    if (parts.length > 1) return parts[1];
                    return cleanUrl.split('/').pop() || null;
                })
                .filter(Boolean) as string[];

            if (filesToRemove.length > 0) {
                const { error: storageError } = await supabase.storage
                    .from('toilet-photos')
                    .remove(filesToRemove);

                if (storageError) {
                    console.error('Помилка Supabase Storage при видаленні:', storageError.message);
                }
            }
        }

        const { error: dbError } = await supabase
            .from('toilets')
            .delete()
            .eq('id', id);

        if (dbError) throw dbError;
    }
}