// liquid glass for mpv --vo=gpu-next (hooks on OUTPUT: after color management, before
// dithering and OSD, so the blur sits under the OSD and ASS plates stay on top).
//
// Structure follows the glass shader embedded in Demetter/ModernGlass modernz.lua
// (LGPL-2.1): downscale -> horizontal gaussian -> vertical gaussian -> composite.
// Loaded at runtime by ui_glass's lib/glass.lua (title bar and popup menus) via
// `change-list glsl-shaders append <file>`.
// Up to 16 rounded rectangles (lg_0 .. lg_15) arrive through glsl-shader-opts, as fractions of the
// OUTPUT texture (HOOKED_size): x, y = top-left corner, w, h = size,
// r = corner radius (fraction of height), a = opacity (fades in and out),
// k = material (0 = dark glass, 1 = milky glass).
// Two regions are processed, everything outside them is returned untouched:
//   lg_band      the top strip (y <= lg_band * height): the title bar's small plates
//   lg_mx/y/w/h  one bounding box for the rest (popup menus), padded by the script
// lg_on = 0 skips every pass.
// Hand-maintained since 2026-12-21 (the original gen_glass.py generator is gone). The slot
// blocks are regular: lg_Nx,y,w,h,r,a,k + one line in lg_sdf_a per slot; keep Glass.SLOTS in
// scripts/ui_glass/lib/glass.lua in sync.
//!PARAM lg_on
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM lg_strength
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_u
//!TYPE DYNAMIC float
//!MINIMUM 0.5
//!MAXIMUM 4.0
1.0
//!PARAM lg_lens
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_shadow
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_tone
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_band
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_pq
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM lg_white
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
1.0
//!PARAM lg_0x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_0y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_0w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_0h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_0r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_0a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_0k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_1k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_2k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_3k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_4k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_5k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_6k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_7k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_8k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_9k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_10k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_11k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_12k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_13k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_14k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15x
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15y
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15w
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15h
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15r
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15a
//!TYPE DYNAMIC float
1.0
//!PARAM lg_15k
//!TYPE DYNAMIC float
0.0
//!PARAM lg_mx
//!TYPE DYNAMIC float
0.0
//!PARAM lg_my
//!TYPE DYNAMIC float
0.0
//!PARAM lg_mw
//!TYPE DYNAMIC float
0.0
//!PARAM lg_mh
//!TYPE DYNAMIC float
0.0

//!HOOK OUTPUT
//!BIND HOOKED
//!SAVE LGA
//!WIDTH HOOKED.w 270 * HOOKED.h /
//!HEIGHT 270
//!WHEN lg_on
//!DESC [liquid glass] downscale
// a fixed 270 rows, so the frost looks the same at any window size
vec4 hook() {
    // box filter over the source texels under this one, with bilinear taps two pixels apart
    int n = clamp(int(ceil(HOOKED_size.y / 540.0)), 1, 8);
    vec4 sum = vec4(0.0);
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            vec2 o = (vec2(float(x), float(y)) - 0.5 * float(n - 1)) * 2.0;
            sum += HOOKED_tex(HOOKED_pos + o * HOOKED_pt);
        }
    }
    return sum / float(n * n);
}

//!HOOK OUTPUT
//!BIND LGA
//!SAVE LGB
//!WIDTH LGA.w
//!HEIGHT LGA.h
//!WHEN lg_on
//!DESC [liquid glass] horizontal blur
vec4 hook() {
    // gaussian, sigma 3 texels of the 270-row image (12 px at 1080p, 24 px at 4K),
    // as 11 bilinear taps: frosted lightly, the picture stays readable through the glass
    const float w[6] = float[](0.13304, 0.23238, 0.13539, 0.05118, 0.01254, 0.00199);
    const float o[6] = float[](0.0, 1.4584, 3.4040, 5.3518, 7.3029, 9.2582);
    vec4 c = LGA_tex(LGA_pos) * w[0];
    for (int i = 1; i < 6; i++) {
        vec2 d = vec2(1.0, 0.0) * o[i] * LGA_pt.x;
        c += (LGA_tex(LGA_pos + d) + LGA_tex(LGA_pos - d)) * w[i];
    }
    return c;
}

//!HOOK OUTPUT
//!BIND LGB
//!SAVE LGC
//!WIDTH LGB.w
//!HEIGHT LGB.h
//!WHEN lg_on
//!DESC [liquid glass] vertical blur
vec4 hook() {
    // gaussian, sigma 3 texels of the 270-row image (12 px at 1080p, 24 px at 4K),
    // as 11 bilinear taps: frosted lightly, the picture stays readable through the glass
    const float w[6] = float[](0.13304, 0.23238, 0.13539, 0.05118, 0.01254, 0.00199);
    const float o[6] = float[](0.0, 1.4584, 3.4040, 5.3518, 7.3029, 9.2582);
    vec4 c = LGB_tex(LGB_pos) * w[0];
    for (int i = 1; i < 6; i++) {
        vec2 d = vec2(0.0, 1.0) * o[i] * LGB_pt.y;
        c += (LGB_tex(LGB_pos + d) + LGB_tex(LGB_pos - d)) * w[i];
    }
    return c;
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND LGC
//!WHEN lg_on
//!DESC [liquid glass] composite

// signed distance (in pixels) to a rounded rectangle given in fractions of the OUTPUT
float lg_box(vec2 p, float x, float y, float w, float h, float r) {
    vec2 half_size = 0.5 * vec2(w, h) * HOOKED_size;
    float rad = r * HOOKED_size.y;
    vec2 q = abs(p - (vec2(x, y) * HOOKED_size + half_size)) - half_size + rad;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
}

// to the nearest surface: signed distance in pixels; also its opacity a (it may be
// fading), its material kind (0 = dark glass, 1 = milky glass), its half height rad
// and the y of its centre
float lg_sdf_a(vec2 p, out float a, out float kind, out float rad, out float cy) {
    float d = 1e6, kd;
    a = 1.0;
    kind = 0.0;
    rad = 1.0;
    cy = 0.0;
    if (lg_0w > 0.0) { kd = lg_box(p, lg_0x, lg_0y, lg_0w, lg_0h, lg_0r); if (kd < d) { d = kd; a = lg_0a; kind = lg_0k; rad = 0.5 * lg_0h * HOOKED_size.y; cy = (lg_0y + 0.5 * lg_0h) * HOOKED_size.y; } }
    if (lg_1w > 0.0) { kd = lg_box(p, lg_1x, lg_1y, lg_1w, lg_1h, lg_1r); if (kd < d) { d = kd; a = lg_1a; kind = lg_1k; rad = 0.5 * lg_1h * HOOKED_size.y; cy = (lg_1y + 0.5 * lg_1h) * HOOKED_size.y; } }
    if (lg_2w > 0.0) { kd = lg_box(p, lg_2x, lg_2y, lg_2w, lg_2h, lg_2r); if (kd < d) { d = kd; a = lg_2a; kind = lg_2k; rad = 0.5 * lg_2h * HOOKED_size.y; cy = (lg_2y + 0.5 * lg_2h) * HOOKED_size.y; } }
    if (lg_3w > 0.0) { kd = lg_box(p, lg_3x, lg_3y, lg_3w, lg_3h, lg_3r); if (kd < d) { d = kd; a = lg_3a; kind = lg_3k; rad = 0.5 * lg_3h * HOOKED_size.y; cy = (lg_3y + 0.5 * lg_3h) * HOOKED_size.y; } }
    if (lg_4w > 0.0) { kd = lg_box(p, lg_4x, lg_4y, lg_4w, lg_4h, lg_4r); if (kd < d) { d = kd; a = lg_4a; kind = lg_4k; rad = 0.5 * lg_4h * HOOKED_size.y; cy = (lg_4y + 0.5 * lg_4h) * HOOKED_size.y; } }
    if (lg_5w > 0.0) { kd = lg_box(p, lg_5x, lg_5y, lg_5w, lg_5h, lg_5r); if (kd < d) { d = kd; a = lg_5a; kind = lg_5k; rad = 0.5 * lg_5h * HOOKED_size.y; cy = (lg_5y + 0.5 * lg_5h) * HOOKED_size.y; } }
    if (lg_6w > 0.0) { kd = lg_box(p, lg_6x, lg_6y, lg_6w, lg_6h, lg_6r); if (kd < d) { d = kd; a = lg_6a; kind = lg_6k; rad = 0.5 * lg_6h * HOOKED_size.y; cy = (lg_6y + 0.5 * lg_6h) * HOOKED_size.y; } }
    if (lg_7w > 0.0) { kd = lg_box(p, lg_7x, lg_7y, lg_7w, lg_7h, lg_7r); if (kd < d) { d = kd; a = lg_7a; kind = lg_7k; rad = 0.5 * lg_7h * HOOKED_size.y; cy = (lg_7y + 0.5 * lg_7h) * HOOKED_size.y; } }
    if (lg_8w > 0.0) { kd = lg_box(p, lg_8x, lg_8y, lg_8w, lg_8h, lg_8r); if (kd < d) { d = kd; a = lg_8a; kind = lg_8k; rad = 0.5 * lg_8h * HOOKED_size.y; cy = (lg_8y + 0.5 * lg_8h) * HOOKED_size.y; } }
    if (lg_9w > 0.0) { kd = lg_box(p, lg_9x, lg_9y, lg_9w, lg_9h, lg_9r); if (kd < d) { d = kd; a = lg_9a; kind = lg_9k; rad = 0.5 * lg_9h * HOOKED_size.y; cy = (lg_9y + 0.5 * lg_9h) * HOOKED_size.y; } }
    if (lg_10w > 0.0) { kd = lg_box(p, lg_10x, lg_10y, lg_10w, lg_10h, lg_10r); if (kd < d) { d = kd; a = lg_10a; kind = lg_10k; rad = 0.5 * lg_10h * HOOKED_size.y; cy = (lg_10y + 0.5 * lg_10h) * HOOKED_size.y; } }
    if (lg_11w > 0.0) { kd = lg_box(p, lg_11x, lg_11y, lg_11w, lg_11h, lg_11r); if (kd < d) { d = kd; a = lg_11a; kind = lg_11k; rad = 0.5 * lg_11h * HOOKED_size.y; cy = (lg_11y + 0.5 * lg_11h) * HOOKED_size.y; } }
    if (lg_12w > 0.0) { kd = lg_box(p, lg_12x, lg_12y, lg_12w, lg_12h, lg_12r); if (kd < d) { d = kd; a = lg_12a; kind = lg_12k; rad = 0.5 * lg_12h * HOOKED_size.y; cy = (lg_12y + 0.5 * lg_12h) * HOOKED_size.y; } }
    if (lg_13w > 0.0) { kd = lg_box(p, lg_13x, lg_13y, lg_13w, lg_13h, lg_13r); if (kd < d) { d = kd; a = lg_13a; kind = lg_13k; rad = 0.5 * lg_13h * HOOKED_size.y; cy = (lg_13y + 0.5 * lg_13h) * HOOKED_size.y; } }
    if (lg_14w > 0.0) { kd = lg_box(p, lg_14x, lg_14y, lg_14w, lg_14h, lg_14r); if (kd < d) { d = kd; a = lg_14a; kind = lg_14k; rad = 0.5 * lg_14h * HOOKED_size.y; cy = (lg_14y + 0.5 * lg_14h) * HOOKED_size.y; } }
    if (lg_15w > 0.0) { kd = lg_box(p, lg_15x, lg_15y, lg_15w, lg_15h, lg_15r); if (kd < d) { d = kd; a = lg_15a; kind = lg_15k; rad = 0.5 * lg_15h * HOOKED_size.y; cy = (lg_15y + 0.5 * lg_15h) * HOOKED_size.y; } }
    return d;
}

float lg_sdf(vec2 p) {
    float a, kind, rad, cy;
    return lg_sdf_a(p, a, kind, rad, cy);
}

// PQ (ST 2084, ITU-R BT.2100 table 5) code value -> nits:
// Y^m1 = (N^(1/m2) - c1) / (c2 - c3 * N^(1/m2)), L = 10000 * Y
float lg_pq_nits(float v) {
    float m1 = 2610.0 / 16384.0;
    float m2 = 2523.0 / 4096.0 * 128.0;
    float c1 = 3424.0 / 4096.0;
    float c2 = 2413.0 / 4096.0 * 32.0;
    float c3 = 2392.0 / 4096.0 * 32.0;
    float n = pow(max(v, 0.0), 1.0 / m2);
    float y = (n - c1) / max(c2 - c3 * n, 1e-9);
    return 10000.0 * pow(max(y, 0.0), 1.0 / m1);
}

// nits -> PQ code value
float lg_pq_code(float nits) {
    float m1 = 2610.0 / 16384.0;
    float m2 = 2523.0 / 4096.0 * 128.0;
    float c1 = 3424.0 / 4096.0;
    float c2 = 2413.0 / 4096.0 * 32.0;
    float c3 = 2392.0 / 4096.0 * 32.0;
    float n = pow(max(nits, 0.0) / 10000.0, m1);
    return pow((c1 + c2 * n) / (1.0 + c3 * n), m2);
}

// The glass works in a space where 0 = black, 1 = reference white of the picture,
// highlights go above 1, spaced like an SDR picture (gamma 2.4). SDR output is
// already in it; PQ output (what an HDR display gets, also for SDR video when
// target-colorspace-hint is on) is converted in and out.
vec3 lg_in(vec3 v, float wn) {
    return pow(vec3(lg_pq_nits(v.r), lg_pq_nits(v.g), lg_pq_nits(v.b)) / wn, vec3(1.0 / 2.4));
}

vec3 lg_out(vec3 v, float wn) {
    vec3 lin = pow(max(v, vec3(0.0)), vec3(2.4)) * wn;
    return vec3(lg_pq_code(lin.r), lg_pq_code(lin.g), lg_pq_code(lin.b));
}

vec4 hook() {
    const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
    vec4 c = HOOKED_tex(HOOKED_pos);
    vec2 p = HOOKED_pos * HOOKED_size;
    float u = lg_u; // layout scale: 1 at the 4K/5K tier (60 px title bar)
    // only the top strip (title bar) and the menu window are processed; the rest of the frame is untouched
    bool in_strip = p.y <= lg_band * HOOKED_size.y;
    bool in_window = lg_mw > 0.0 && p.x >= lg_mx * HOOKED_size.x && p.x <= (lg_mx + lg_mw) * HOOKED_size.x
        && p.y >= lg_my * HOOKED_size.y && p.y <= (lg_my + lg_mh) * HOOKED_size.y;
    if (!in_strip && !in_window) return c;
    float alpha, kind, rad, cy;
    float d = lg_sdf_a(p, alpha, kind, rad, cy);
    if (d > 48.0 * u) return c;

    bool pq = lg_pq == 1;
    float wn = max(lg_pq_nits(lg_white), 1e-6); // reference white in nits (PQ output only)

    if (d > 0.0) {
        // the shadow the glass casts: wide, soft, a little deeper over bright pictures
        if (lg_shadow > 0.0) {
            float a2, k2, r2, c2;
            float ds = max(lg_sdf_a(p - vec2(0.0, 9.0 * u), a2, k2, r2, c2), 0.0) / (16.0 * u);
            vec3 s = HOOKED_tex(HOOKED_pos).rgb;
            if (pq) s = lg_in(s, wn);
            float under = dot(s, luma);
            float k = lg_shadow * a2 * mix(0.06, 0.15, smoothstep(0.15, 0.85, under));
            c.rgb *= 1.0 - k * exp(-0.5 * ds * ds);
        }
        if (d >= 0.5) return c;
    }

    // outward normal of the nearest edge
    vec2 nx = vec2(1.0, 0.0);
    vec2 n = vec2(lg_sdf(p + nx.xy) - lg_sdf(p - nx.xy), lg_sdf(p + nx.yx) - lg_sdf(p - nx.yx));
    n = dot(n, n) > 1e-8 ? normalize(n) : vec2(0.0, -1.0);

    // a slab whose edge rounds off like a lens: near the rim it takes the picture from
    // further inside and squeezes it toward the edge; the middle stays true.
    // The rounded band is 20 layout pixels on big surfaces, at most half the height on small ones
    float zone = max(min(20.0 * u, 0.5 * rad), 1.0);
    float e = clamp(1.0 + min(d, 0.0) / zone, 0.0, 1.0); // 1 at the edge, 0 inside
    float slope = e / sqrt(max(1.0 - e * e, 0.05));
    float bend = alpha * lg_lens * 0.16 * zone * slope;
    vec2 q = clamp((p - n * bend) / HOOKED_size, vec2(0.0), vec2(1.0));
    vec3 raw = LGC_tex(q).rgb;
    vec3 g = pq ? lg_in(raw, wn) : raw;

    // vibrancy, and nothing behind the glass brighter than white
    float l = dot(g, luma);
    g = clamp(mix(vec3(l), g, 1.35), 0.0, 1.0);

    // how bright the picture around is (measured over an area, so a bright spot stays
    // brighter than what is around it)
    vec2 o = 10.0 * LGC_pt;
    vec3 around = g;
    vec3 t;
    t = LGC_tex(q + vec2(o.x, 0.0)).rgb; around += pq ? lg_in(t, wn) : t;
    t = LGC_tex(q - vec2(o.x, 0.0)).rgb; around += pq ? lg_in(t, wn) : t;
    t = LGC_tex(q + vec2(0.0, o.y)).rgb; around += pq ? lg_in(t, wn) : t;
    t = LGC_tex(q - vec2(0.0, o.y)).rgb; around += pq ? lg_in(t, wn) : t;
    float under = dot(around, luma) / 5.0;
    float bright = smoothstep(0.15, 0.85, under);
    float lifted = smoothstep(0.05, 0.70, under);

    // dark glass: the brighter the picture, the deeper the glass. Over a white picture the
    // glass sits at a bit over half of the white of the text (in this space, measured against
    // reference white), which is as light as it gets while white text, with its soft dark
    // halo, still reads; the same value whether or not the picture itself is boosted.
    // A faint lift towards white over dark pictures.
    vec3 g_dark = g * (1.0 - lg_tone * 0.38 * bright) + (vec3(1.0) - g) * (lg_tone * 0.06 * (1.0 - clamp(under, 0.0, 1.0)));
    // milky glass: the picture behind is held below seven tenths of white, then pulled
    // towards white, the more the darker the picture is
    vec3 g_milky = mix(min(g, vec3(0.70)), vec3(1.0), mix(0.38, 0.12, lifted));
    // kind: 0 = dark glass, 1 = milky glass, 2 = dark glass laid out as a panel (menus);
    // lg_Nk = 2 comes from the lua side (lib/glass.lua)
    bool panel = kind > 1.5;
    g = mix(g_dark, g_milky, min(kind, 1.0));

    // sheen: lit from above, the top of every surface is glossier than its foot, so even a
    // flat picture behind it gets a curved, polished look
    // Panels (menus) take no gradient at all (2026-12-22): the whole panel keeps the even
    // middle tone, which is the average look of the title bar's small plates. Their lit top
    // (s = 1) spread over a whole menu reads as a veil over the picture.
    float srad = min(rad, 48.0 * u);
    float ty = clamp((p.y - cy) / max(srad, 1.0), -1.0, 1.0); // -1 at the top edge, 1 at the bottom
    float s = panel ? 0.5 : 0.5 - 0.5 * ty;
    g += alpha * lg_lens * (0.11 * s * s - 0.07 * (1.0 - s) * (1.0 - s));

    // the rounded edge squeezes the picture towards the rim and darkens there, the last
    // couple of pixels most of all: an inner contour that holds the shape over any picture
    g *= 1.0 - alpha * lg_lens * mix(0.14, 0.50, e) * e * e;

    // light: a hairline along the rim, brightest where it faces the light (upper left), a
    // fainter one along the whole foot (light bouncing off what the glass rests on, so the
    // bottom is lit alike on the left and the right, with no dip in between), and a soft
    // glow across the rounded edge
    float f = dot(n, vec2(-0.6, -0.8));
    float fp = max(f, 0.0), fn = max(n.y, 0.0);
    float lit = 0.25 + 0.75 * fp * fp + 0.45 * fn * fn;
    float hw = max(0.9, 0.75 * u);
    float line = exp(-pow((d + hw) / hw, 2.0));
    g += alpha * lg_lens * lit * (1.05 * line + 0.10 * e * e * e);

    // Panels (menus) let the picture itself through: this share of the unblurred picture stays
    // visible over the blurred, darkened glass, so a large menu reads as transparent glass
    // rather than a sheet, while its rim and sheen stay at full strength
    // (2026-12-22: started at a quarter, raised to 0.45 at the user's request: more see-through)
    float m = clamp(0.5 - d, 0.0, 1.0) * lg_strength * alpha * (panel ? 0.55 : 1.0);
    vec3 outc = pq ? lg_out(g, wn) : g;
    return vec4(mix(c.rgb, outc, m), c.a);
}
