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
// 2026-12-26: 新增 glass-style=liquid（边缘透镜折射、轻微色散、边缘/四角高光、相邻底板融合）与自动压暗底色、
// 时间平滑。思路/数学参考 MajorVon/mpv-liquid-glass (LGPL-2.1) 的平滑最小值与自适应压暗，按本项目结构独立实现。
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
//!PARAM lg_0g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_1g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_2g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_3g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_4g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_5g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_6g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_7g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_8g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_9g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_10g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_11g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_12g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_13g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_14g
//!TYPE DYNAMIC float
0.0
//!PARAM lg_15g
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

//!PARAM lg_style
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM lg_autodim
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM lg_acc_paused
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM lg_acc_gen
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 65000
1

//!BUFFER LG_ACC_STATE
//!VAR float acc_mean[2304];
//!VAR float acc_peak[2304];
//!VAR uint acc_gen[2304];
//!STORAGE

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
//!BIND LGC
//!SAVE LG_ACC_F
//!WIDTH 64
//!HEIGHT 36
//!WHEN lg_on
//!DESC [liquid glass] backdrop brightness analysis
// 2026-12-26: 自动压暗底色：从已有的模糊结果 LGC 取每个小格附近一小片采样点，算平均亮度和峰值。
// 亮度空间与合成阶段一致（0 = 黑，1 = OSD 白位 lg_white / 参考白），PQ 输出下同样以 OSD 白位为锚点。
float lg_acc_pq_nits(float v) {
    float m1 = 2610.0 / 16384.0;
    float m2 = 2523.0 / 4096.0 * 128.0;
    float c1 = 3424.0 / 4096.0;
    float c2 = 2413.0 / 4096.0 * 32.0;
    float c3 = 2392.0 / 4096.0 * 32.0;
    float n = pow(max(v, 0.0), 1.0 / m2);
    float y = (n - c1) / max(c2 - c3 * n, 1e-9);
    return 10000.0 * pow(max(y, 0.0), 1.0 / m1);
}
vec3 lg_acc_to_work(vec3 v, float wn) {
    return pow(vec3(lg_acc_pq_nits(v.r), lg_acc_pq_nits(v.g), lg_acc_pq_nits(v.b)) / wn, vec3(1.0 / 2.4));
}
float lg_acc_luma(vec2 uv, float wn) {
    vec3 raw = LGC_tex(clamp(uv, vec2(0.0), vec2(1.0))).rgb;
    vec3 g = lg_pq == 1 ? lg_acc_to_work(raw, wn) : raw;
    return clamp(dot(g, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0);
}
vec4 hook() {
    if (lg_autodim == 0) return vec4(0.0);
    float wn = max(lg_acc_pq_nits(lg_white), 1e-6);
    vec2 o = vec2(1.0 / 64.0, 1.0 / 36.0) * 0.33;
    vec2 uv = LGC_pos;
    float l00 = lg_acc_luma(uv + vec2(-o.x, -o.y), wn);
    float l01 = lg_acc_luma(uv + vec2( 0.0, -o.y), wn);
    float l02 = lg_acc_luma(uv + vec2( o.x, -o.y), wn);
    float l10 = lg_acc_luma(uv + vec2(-o.x,  0.0), wn);
    float l11 = lg_acc_luma(uv, wn);
    float l12 = lg_acc_luma(uv + vec2( o.x,  0.0), wn);
    float l20 = lg_acc_luma(uv + vec2(-o.x,  o.y), wn);
    float l21 = lg_acc_luma(uv + vec2( 0.0,  o.y), wn);
    float l22 = lg_acc_luma(uv + vec2( o.x,  o.y), wn);
    float mean_l = (l00 + l01 + l02 + l10 + l11 + l12 + l20 + l21 + l22) / 9.0;
    float peak_l = max(max(max(l00, l01), max(l02, l10)), max(max(l11, l12), max(max(l20, l21), l22)));
    return vec4(mean_l, peak_l, 0.0, 1.0);
}

//!HOOK OUTPUT
//!BIND LG_ACC_F
//!BIND LG_ACC_STATE
//!SAVE LG_ACC_S
//!COMPUTE 8 8 8 8
//!WIDTH 64
//!HEIGHT 36
//!WHEN lg_on
//!DESC [liquid glass] backdrop brightness temporal smooth
// 2026-12-26: 3x3 空间平滑 + 逐格时间平滑（亮变快、暗变慢），避免画面变化时底板亮度闪烁。
void hook() {
    ivec2 pos = ivec2(gl_GlobalInvocationID.xy);
    if (pos.x >= 64 || pos.y >= 36) return;
    uint idx = uint(pos.y) * 64u + uint(pos.x);
    if (lg_autodim == 0) {
        imageStore(out_image, pos, vec4(0.0));
        return;
    }
    vec2 inv = vec2(1.0 / 64.0, 1.0 / 36.0);
    vec2 uv = (vec2(pos) + 0.5) * inv;
    float sum_m = 0.0;
    float local_peak = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec4 t = LG_ACC_F_tex(clamp(uv + vec2(float(x), float(y)) * inv, vec2(0.0), vec2(1.0)));
            sum_m += t.r;
            local_peak = max(local_peak, t.g);
        }
    }
    float target_m = sum_m / 9.0;
    float target_p = mix(LG_ACC_F_tex(uv).g, local_peak, 0.55);
    float atk = lg_acc_paused == 1 ? 1.0 : 0.154;
    float rel = lg_acc_paused == 1 ? 1.0 : 0.047;
    float out_m = target_m;
    float out_p = target_p;
    if (acc_gen[idx] != uint(lg_acc_gen)) {
        acc_gen[idx] = uint(lg_acc_gen);
    } else {
        float dm = target_m - acc_mean[idx];
        out_m = abs(dm) < 0.006 ? acc_mean[idx] : acc_mean[idx] + dm * (dm > 0.0 ? atk : rel);
        float dp = target_p - acc_peak[idx];
        out_p = abs(dp) < 0.006 ? acc_peak[idx] : acc_peak[idx] + dp * (dp > 0.0 ? atk : rel);
    }
    acc_mean[idx] = out_m;
    acc_peak[idx] = out_p;
    imageStore(out_image, pos, vec4(out_m, out_p, 0.0, 1.0));
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND LGC
//!BIND LG_ACC_S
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

// 2026-12-26: 相邻玻璃块融合（仅 liquid 风格调用；classic 仍走上面的 lg_sdf_a）。
// 思路参考 MajorVon/mpv-liquid-glass (LGPL-2.1)：对声明可融合（lg_Ng=1）的顶栏底板做多项式平滑最小值，
// 距离靠近的圆角矩形会像液体一样连成一体；属性按邻近程度平滑混合。
float lg_smin(float a, float b, float k) {
    if (k <= 1e-4) return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

void lg_accum_liq(vec2 p, float x, float y, float w, float h, float r, float a, float kind, float merge, float km,
    inout float gd, inout float ga, inout float gk, inout float gr, inout float gcy,
    inout float sd, inout float sa, inout float sk, inout float sr, inout float scy) {
    if (w <= 0.0) return;
    float d = lg_box(p, x, y, w, h, r);
    float rad = 0.5 * h * HOOKED_size.y;
    float cy = (y + 0.5 * h) * HOOKED_size.y;
    if (merge > 0.5) {
        if (gd > 1e5) {
            gd = d; ga = a; gk = kind; gr = rad; gcy = cy;
        } else {
            float wgt = clamp(0.5 + 0.5 * (d - gd) / max(km, 1e-4), 0.0, 1.0);
            ga = mix(a, ga, wgt);
            gk = mix(kind, gk, wgt);
            gr = mix(rad, gr, wgt);
            gcy = mix(cy, gcy, wgt);
            gd = lg_smin(gd, d, km);
        }
    } else if (d < sd) {
        sd = d; sa = a; sk = kind; sr = rad; scy = cy;
    }
}

float lg_sdf_liq(vec2 p, out float a, out float kind, out float rad, out float cy) {
    float gd = 1e6, ga = 1.0, gk = 0.0, gr = 1.0, gcy = 0.0;
    float sd = 1e6, sa = 1.0, sk = 0.0, sr = 1.0, scy = 0.0;
    float km = 22.0 * lg_u;
    lg_accum_liq(p, lg_0x, lg_0y, lg_0w, lg_0h, lg_0r, lg_0a, lg_0k, lg_0g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_1x, lg_1y, lg_1w, lg_1h, lg_1r, lg_1a, lg_1k, lg_1g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_2x, lg_2y, lg_2w, lg_2h, lg_2r, lg_2a, lg_2k, lg_2g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_3x, lg_3y, lg_3w, lg_3h, lg_3r, lg_3a, lg_3k, lg_3g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_4x, lg_4y, lg_4w, lg_4h, lg_4r, lg_4a, lg_4k, lg_4g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_5x, lg_5y, lg_5w, lg_5h, lg_5r, lg_5a, lg_5k, lg_5g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_6x, lg_6y, lg_6w, lg_6h, lg_6r, lg_6a, lg_6k, lg_6g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_7x, lg_7y, lg_7w, lg_7h, lg_7r, lg_7a, lg_7k, lg_7g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_8x, lg_8y, lg_8w, lg_8h, lg_8r, lg_8a, lg_8k, lg_8g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_9x, lg_9y, lg_9w, lg_9h, lg_9r, lg_9a, lg_9k, lg_9g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_10x, lg_10y, lg_10w, lg_10h, lg_10r, lg_10a, lg_10k, lg_10g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_11x, lg_11y, lg_11w, lg_11h, lg_11r, lg_11a, lg_11k, lg_11g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_12x, lg_12y, lg_12w, lg_12h, lg_12r, lg_12a, lg_12k, lg_12g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_13x, lg_13y, lg_13w, lg_13h, lg_13r, lg_13a, lg_13k, lg_13g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_14x, lg_14y, lg_14w, lg_14h, lg_14r, lg_14a, lg_14k, lg_14g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    lg_accum_liq(p, lg_15x, lg_15y, lg_15w, lg_15h, lg_15r, lg_15a, lg_15k, lg_15g, km, gd, ga, gk, gr, gcy, sd, sa, sk, sr, scy);
    if (gd < sd) {
        a = ga; kind = gk; rad = gr; cy = gcy;
        return gd;
    }
    a = sa; kind = sk; rad = sr; cy = scy;
    return sd;
}

float lg_dist_style(vec2 p) {
    if (lg_style == 1) {
        float a, kind, rad, cy;
        return lg_sdf_liq(p, a, kind, rad, cy);
    }
    return lg_sdf(p);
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
    bool liq = lg_style == 1;
    float alpha, kind, rad, cy;
    float d;
    if (liq) d = lg_sdf_liq(p, alpha, kind, rad, cy);
    else d = lg_sdf_a(p, alpha, kind, rad, cy);
    if (d > 48.0 * u) return c;

    bool pq = lg_pq == 1;
    float wn = max(lg_pq_nits(lg_white), 1e-6); // reference white in nits (PQ output only)

    if (d > 0.0) {
        // the shadow the glass casts: wide, soft, a little deeper over bright pictures
        if (lg_shadow > 0.0) {
            float a2, k2, r2, c2;
            float ds;
            if (liq) ds = lg_sdf_liq(p - vec2(0.0, 9.0 * u), a2, k2, r2, c2);
            else ds = lg_sdf_a(p - vec2(0.0, 9.0 * u), a2, k2, r2, c2);
            ds = max(ds, 0.0) / (16.0 * u);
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
    vec2 n = vec2(lg_dist_style(p + nx.xy) - lg_dist_style(p - nx.xy),
        lg_dist_style(p + nx.yx) - lg_dist_style(p - nx.yx));
    n = dot(n, n) > 1e-8 ? normalize(n) : vec2(0.0, -1.0);

    // a slab whose edge rounds off like a lens: near the rim it takes the picture from
    // further inside and squeezes it toward the edge; the middle stays true.
    // The rounded band is 20 layout pixels on big surfaces, at most half the height on small ones
    float zone = max(min(20.0 * u, 0.5 * rad), 1.0);
    float e = clamp(1.0 + min(d, 0.0) / zone, 0.0, 1.0); // 1 at the edge, 0 inside
    float slope = e / sqrt(max(1.0 - e * e, 0.05));
    // 2026-12-26: liquid 风格边缘折光更强；classic 保持原来的 0.16
    float bend = alpha * lg_lens * (liq ? 0.30 : 0.16) * zone * slope;
    vec2 q = clamp((p - n * bend) / HOOKED_size, vec2(0.0), vec2(1.0));
    vec3 raw;
    if (liq) {
        // 轻微色散：沿边缘法线把 R/B 各错开一点，边缘出现很淡的彩色边
        float dsp = 1.8 * u * e * e;
        vec2 cd = n * dsp / HOOKED_size;
        vec2 qr = clamp(q + cd, vec2(0.0), vec2(1.0));
        vec2 qb = clamp(q - cd, vec2(0.0), vec2(1.0));
        raw = vec3(LGC_tex(qr).r, LGC_tex(q).g, LGC_tex(qb).b);
    } else {
        raw = LGC_tex(q).rgb;
    }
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

    // 2026-12-26: 自动压暗底色：用时间平滑后的模糊底板平均亮度/峰值判断画面亮不亮，
    // 越亮把玻璃体压得越深，保证白色文字可读；暗画面不压。HDR/PQ 下同样以 lg_white 为锚点。
    float dim_amt = 0.0;
    if (lg_autodim == 1) {
        vec4 acc = LG_ACC_S_tex(clamp(p / HOOKED_size, vec2(0.0), vec2(1.0)));
        float drive = clamp(max(mix(acc.r, acc.g, 0.55), acc.r * 1.15), 0.0, 1.0);
        dim_amt = smoothstep(0.08, 0.85, drive);
        g *= 1.0 - 0.38 * dim_amt;
    }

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

    // 2026-12-26: liquid 风格额外的边缘/四角高光（法线越靠近对角线 = 圆角处越亮）
    if (liq) {
        float corner = clamp(min(abs(n.x), abs(n.y)) * 1.7, 0.0, 1.0);
        corner *= corner;
        float rim = e * e;
        g += alpha * lg_lens * (0.30 * rim * rim * (0.35 + 0.65 * max(f, 0.0))
            + 0.20 * corner * e * (0.4 + 0.6 * lit)
            + 0.18 * line * line);
    }

    // Panels (menus) let the picture itself through: this share of the unblurred picture stays
    // visible over the blurred, darkened glass, so a large menu reads as transparent glass
    // rather than a sheet, while its rim and sheen stay at full strength
    // (2026-12-22: started at a quarter, raised to 0.45 at the user's request: more see-through)
    float m = clamp(0.5 - d, 0.0, 1.0) * lg_strength * alpha * (panel ? 0.55 : 1.0);
    // liquid 风格：底板（含高光线）不超过参考白（= OSD 白字锚点），避免底板比白字亮
    if (liq) g = min(g, vec3(1.0));
    // 自动压暗开启时：亮画面下把整块底板（含高光线）压在白字亮度以下，避免底板比白字亮
    if (lg_autodim == 1) g = min(g, vec3(mix(1.0, 0.82, dim_amt)));
    vec3 outc = pq ? lg_out(g, wn) : g;
    return vec4(mix(c.rgb, outc, m), c.a);
}
