export const resolveToiletImageUrl = (imageReference: string, bucketBaseUrl: string): string => {
    if (!imageReference) return ''

    try {
        const baseUrl = new URL(bucketBaseUrl)
        if (!baseUrl.pathname.endsWith('/')) {
            baseUrl.pathname += '/'
        }

        const imageUrl = new URL(imageReference, baseUrl)
        if (imageUrl.origin !== baseUrl.origin || !imageUrl.pathname.startsWith(baseUrl.pathname)) {
            return ''
        }

        return imageUrl.toString()
    } catch {
        return ''
    }
}
