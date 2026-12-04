#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// 8x8 ordered (Bayer) threshold in 0...1, computed with bit interleaving.
static float bayer8(float2 cell) {
    int2 i = int2(fmod(cell, 8.0));
    if (i.x < 0) i.x += 8;
    if (i.y < 0) i.y += 8;
    int a = i.x ^ i.y;
    int b = i.y;
    int v = ((a & 1) << 5) | ((b & 1) << 4)
          | ((a & 2) << 2) | ((b & 2) << 1)
          | ((a & 4) >> 1) | ((b & 4) >> 2);
    return (float(v) + 0.5) / 64.0;
}

// Slow, layered sine-warp field in 0...1. Cheap, no textures, no noise lookups.
static float flow(float2 p, float t) {
    float v = 0.0;
    v += sin(p.x * 2.1 + t * 0.21 + sin(p.y * 1.7 - t * 0.13) * 1.7);
    v += sin(p.y * 2.9 - t * 0.17 + sin(p.x * 1.3 + t * 0.09) * 2.1) * 0.8;
    v += sin((p.x + p.y) * 1.6 + t * 0.12 + sin(p.x * 3.1 - p.y * 0.8) * 0.6) * 0.6;
    return v / 2.4 * 0.5 + 0.5;
}

// Full-window ordered-dither background. Dense on the edges, thinning toward
// the middle so that the content column sits in calm space.
[[stitchable]] half4 ditherField(float2 position, half4 color,
                                 float2 size, float time, float cell,
                                 half4 ink, float strength) {
    float2 cp = floor(position / cell);
    float2 q = (cp * cell) / max(size.y, 1.0);
    // two warped octaves -> ridged, terrain-like masses (stacked dither contours)
    float f = flow(q * 1.5, time) * 0.65 + flow(q * 3.4 + 7.0, time * 1.3) * 0.35;
    float ridge = 1.0 - abs(f * 2.0 - 1.0);
    ridge = smoothstep(0.42, 0.98, ridge);

    float2 n = (position / size) * 2.0 - 1.0;
    float edge = smoothstep(0.05, 1.10, length(n * float2(1.0, 0.85)));
    float lum = ridge * (0.12 + edge * 1.05) * strength;
    lum = clamp(lum, 0.0, 1.0);

    float on = step(bayer8(cp), lum);
    return mix(color, half4(ink.rgb, 1.0h), half(on) * ink.a);
}

// Theme-switch dissolve: erases the old-theme snapshot as a dithered radial
// wave. A one-cell-thick ring of ink pixels rides on the wavefront.
[[stitchable]] half4 ditherWipe(float2 position, half4 color,
                                float2 origin, float progress, float maxR,
                                float cell, half4 ring) {
    float2 cp = floor(position / cell);
    float th = bayer8(cp);
    float band = maxR * 0.16;
    float r = progress * (maxR + band);
    float x = (r - distance(position, origin)) / band;   // <=0 untouched, >=1 erased

    if (x >= 1.0) { return half4(0.0h); }
    if (x <= 0.0) { return color; }

    float keep = step(x, th);                            // old pixel survives
    float rim = step(th, x) * step(x, th + 0.16);        // freshly erased -> ink
    half4 ringPM = half4(ring.rgb * ring.a, ring.a);
    half4 out = color * half(keep);
    return mix(out, ringPM, half(rim));
}
