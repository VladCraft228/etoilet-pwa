import assert from 'node:assert/strict'
import test from 'node:test'
import { buildGisReportHtml } from '../src/analytics/utils/spatialStats.ts'
import { resolveToiletImageUrl } from '../src/components/utils/imageUrl.ts'

test('GIS HTML report escapes untrusted toilet address and ID', () => {
    const html = buildGisReportHtml(
        [{
            id: '<svg onload=alert(1)>',
            type: 'public',
            latitude: 48.46,
            longitude: 35.04,
            address: '<img src=x onerror=alert(1)>'
        }],
        {
            totalToilets: 1,
            bufferRadiusKm: 1,
            avgNearestNeighborDistanceMeters: 10,
            minNearestDistanceMeters: 10,
            maxNearestDistanceMeters: 10
        }
    )

    assert.match(html, /&lt;svg onload=alert\(1\)&gt;/)
    assert.match(html, /&lt;img src=x onerror=alert\(1\)&gt;/)
    assert.doesNotMatch(html, /<img src=x onerror=alert\(1\)>/)
})

test('toilet images resolve only to the configured public bucket', () => {
    const bucketBase = 'https://stage.example.supabase.co/storage/v1/object/public/toilet-photos/'
    const imagePath = 'c0ffee00-cafe-4000-8000-000000000001_123_toilet.png'

    assert.equal(resolveToiletImageUrl(imagePath, bucketBase), `${bucketBase}${imagePath}`)
    assert.equal(
        resolveToiletImageUrl(`${bucketBase}${imagePath}`, bucketBase),
        `${bucketBase}${imagePath}`
    )
    assert.equal(resolveToiletImageUrl('https://attacker.example/pixel.png', bucketBase), '')
    assert.equal(resolveToiletImageUrl('javascript:alert(1)', bucketBase), '')
})
