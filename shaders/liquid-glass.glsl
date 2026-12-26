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
// k = material (0 = dark glass, 1 = milky glass), d = dim factor for parent menus (0 = normal).
// Two regions are processed, everything outside them is returned untouched:
//   lg_band      the top strip (y <= lg_band * height): the title bar's small plates
//   lg_mx/y/w/h  one bounding box for the rest (popup menus), padded by the script
// lg_on = 0 skips every pass.
// Hand-maintained since 2026-12-21 (the original gen_glass.py generator is gone). The slot
// blocks are regular: lg_Nx,y,w,h,r,a,k + one line in lg_sdf_a per slot; keep Glass.SLOTS in
// scripts/ui_glass/lib/glass.lua in sync.
// 2026-12-26: 新增 glass-style=liquid（外观取自 MajorVon/mpv-liquid-glass 的「液态」主题，LGPL-2.1，移植处见
// lg_liq_box / lg_liquid 段首的来源说明）、自动压暗底色（思路来自同一项目，按本项目结构独立实现）与时间平滑。
// classic（默认）风格的合成代码保持原样。
// 液态风格的光学参数 lg_refract / lg_disp / lg_fresnel / lg_vib / lg_blur 取 liquid-glass 主题运行时的值
// （2026-12-26 实测参考项目 shader.lua 下发的 mzg_*：refract=1.00、disp=0.35、fresnel=0.70、vib=1.00、blur=0.14），
// classic 风格不读它们（着色器指令之间不能夹注释，所以说明写在这里）。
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
//!PARAM lg_0d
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
//!PARAM lg_1d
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
//!PARAM lg_2d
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
//!PARAM lg_3d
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
//!PARAM lg_4d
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
//!PARAM lg_5d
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
//!PARAM lg_6d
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
//!PARAM lg_7d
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
//!PARAM lg_8d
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
//!PARAM lg_9d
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
//!PARAM lg_10d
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
//!PARAM lg_11d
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
//!PARAM lg_12d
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
//!PARAM lg_13d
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
//!PARAM lg_14d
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
//!PARAM lg_15d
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

//!PARAM lg_refract
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 2.0
1.0
//!PARAM lg_disp
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 2.0
0.35
//!PARAM lg_fresnel
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.5
0.70
//!PARAM lg_vib
//!TYPE DYNAMIC float
//!MINIMUM 0.8
//!MAXIMUM 1.6
1.00
//!PARAM lg_blur
//!TYPE DYNAMIC float
//!MINIMUM 0.0
//!MAXIMUM 1.0
0.14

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

// 对方靠 mzg_Nf 标出菜单底板；本项目里材质 kind = 2 就是「按菜单面板的材质画」（登记时带 panel），
// 顶栏的标题 / 窗口按钮底板和弹出菜单面板都带它，所以 liquid 风格下三者的着色、鲜艳度、斜面宽度一致。
// （2026-12-26 之前这里还按位置区分：顶栏带之内的底板被当成另一种更透的材质。）
float lg_liq_menu(float k) {
    return k > 1.5 ? 1.0 : 0.0;
}

// liquid 风格的表面：距离、不透明度、菜单权重、边缘斜面宽度（bezel）、内面中心的位移。
// lg_liq_box / lg_liq_accum / lg_liq_surface 取自 MajorVon/mpv-liquid-glass
// (src/scripts/liquid_glass/glass/liquid-glass.glsl，LGPL-2.1) 的 mzg_box / mzg_accum / mzg_surface，
// 改动：矩形从 4 个扩到本项目的 16 个槽位（lg_N，坐标仍是 OUTPUT 的比例），
// 对方的「菜单标志」换成材质 kind = 2（lg_liq_menu），picture-margin 混合（本项目底板都在画面内）省略。
struct LgSurf {
    float distance_px;
    vec4 material;   // x = opacity during fades, y = menu weight, z = bezel width, w = dim (parent menu)
    vec2 body_ray;   // displacement on the shallow inner face, in picture pixels
};

LgSurf lg_liq_box(vec2 p, float x, float y, float w, float h, float r, float alpha, float menu, float dim) {
    vec2 half_size = 0.5 * vec2(w, h) * HOOKED_size;
    float short_half = min(half_size.x, half_size.y);
    float rad = min(r * HOOKED_size.y, short_half);
    vec2 to_center = vec2(x, y) * HOOKED_size + half_size - p;
    vec2 q = abs(to_center) - half_size + rad;
    float distance_px = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
    float bezel = min(0.70 * rad, 0.35 * short_half);
    float gain = min(0.025, 0.18 * rad / max(max(half_size.x, half_size.y), 1.0));
    LgSurf s;
    s.distance_px = distance_px;
    s.material = vec4(alpha, menu, bezel, dim);
    s.body_ray = to_center * gain;
    return s;
}

// Blend the ray as well as the contour where the dock and volume surfaces join.
void lg_liq_accum(LgSurf box, float merged, float k_merge, inout LgSurf group, inout LgSurf single) {
    if (merged > 0.5) {
        float weight = clamp(0.5 + 0.5 * (box.distance_px - group.distance_px) / max(k_merge, 1e-4), 0.0, 1.0);
        group.material = mix(box.material, group.material, weight);
        group.body_ray = mix(box.body_ray, group.body_ray, weight);
        group.distance_px = lg_smin(group.distance_px, box.distance_px, k_merge);
    } else if (box.distance_px < single.distance_px) {
        single = box;
    }
}

// 2026-12-26: 相邻玻璃块融合：声明可融合（lg_Ng=1）的顶栏小底板之间用平滑最小值连成一体，
// 距离靠近时属性按邻近程度混合；其余底板各算各的。classic 风格不走这里（见 lg_sdf_a）。
LgSurf lg_liq_surface(vec2 p) {
    LgSurf group; group.distance_px = 1e6; group.material = vec4(0.0); group.body_ray = vec2(0.0);
    LgSurf single = group;
    float km = 22.0 * lg_u;
    if (lg_0w > 0.0) lg_liq_accum(lg_liq_box(p, lg_0x, lg_0y, lg_0w, lg_0h, lg_0r, lg_0a, lg_liq_menu(lg_0k), lg_0d), lg_0g, km, group, single);
    if (lg_1w > 0.0) lg_liq_accum(lg_liq_box(p, lg_1x, lg_1y, lg_1w, lg_1h, lg_1r, lg_1a, lg_liq_menu(lg_1k), lg_1d), lg_1g, km, group, single);
    if (lg_2w > 0.0) lg_liq_accum(lg_liq_box(p, lg_2x, lg_2y, lg_2w, lg_2h, lg_2r, lg_2a, lg_liq_menu(lg_2k), lg_2d), lg_2g, km, group, single);
    if (lg_3w > 0.0) lg_liq_accum(lg_liq_box(p, lg_3x, lg_3y, lg_3w, lg_3h, lg_3r, lg_3a, lg_liq_menu(lg_3k), lg_3d), lg_3g, km, group, single);
    if (lg_4w > 0.0) lg_liq_accum(lg_liq_box(p, lg_4x, lg_4y, lg_4w, lg_4h, lg_4r, lg_4a, lg_liq_menu(lg_4k), lg_4d), lg_4g, km, group, single);
    if (lg_5w > 0.0) lg_liq_accum(lg_liq_box(p, lg_5x, lg_5y, lg_5w, lg_5h, lg_5r, lg_5a, lg_liq_menu(lg_5k), lg_5d), lg_5g, km, group, single);
    if (lg_6w > 0.0) lg_liq_accum(lg_liq_box(p, lg_6x, lg_6y, lg_6w, lg_6h, lg_6r, lg_6a, lg_liq_menu(lg_6k), lg_6d), lg_6g, km, group, single);
    if (lg_7w > 0.0) lg_liq_accum(lg_liq_box(p, lg_7x, lg_7y, lg_7w, lg_7h, lg_7r, lg_7a, lg_liq_menu(lg_7k), lg_7d), lg_7g, km, group, single);
    if (lg_8w > 0.0) lg_liq_accum(lg_liq_box(p, lg_8x, lg_8y, lg_8w, lg_8h, lg_8r, lg_8a, lg_liq_menu(lg_8k), lg_8d), lg_8g, km, group, single);
    if (lg_9w > 0.0) lg_liq_accum(lg_liq_box(p, lg_9x, lg_9y, lg_9w, lg_9h, lg_9r, lg_9a, lg_liq_menu(lg_9k), lg_9d), lg_9g, km, group, single);
    if (lg_10w > 0.0) lg_liq_accum(lg_liq_box(p, lg_10x, lg_10y, lg_10w, lg_10h, lg_10r, lg_10a, lg_liq_menu(lg_10k), lg_10d), lg_10g, km, group, single);
    if (lg_11w > 0.0) lg_liq_accum(lg_liq_box(p, lg_11x, lg_11y, lg_11w, lg_11h, lg_11r, lg_11a, lg_liq_menu(lg_11k), lg_11d), lg_11g, km, group, single);
    if (lg_12w > 0.0) lg_liq_accum(lg_liq_box(p, lg_12x, lg_12y, lg_12w, lg_12h, lg_12r, lg_12a, lg_liq_menu(lg_12k), lg_12d), lg_12g, km, group, single);
    if (lg_13w > 0.0) lg_liq_accum(lg_liq_box(p, lg_13x, lg_13y, lg_13w, lg_13h, lg_13r, lg_13a, lg_liq_menu(lg_13k), lg_13d), lg_13g, km, group, single);
    if (lg_14w > 0.0) lg_liq_accum(lg_liq_box(p, lg_14x, lg_14y, lg_14w, lg_14h, lg_14r, lg_14a, lg_liq_menu(lg_14k), lg_14d), lg_14g, km, group, single);
    if (lg_15w > 0.0) lg_liq_accum(lg_liq_box(p, lg_15x, lg_15y, lg_15w, lg_15h, lg_15r, lg_15a, lg_liq_menu(lg_15k), lg_15d), lg_15g, km, group, single);
    return group.distance_px < single.distance_px ? group : single;
}

float lg_liq_sdf(vec2 p) {
    return lg_liq_surface(p).distance_px;
}

// C2-friendly convex bezel height profile (88% quartic squircle + 12% circular lens)
// so curvature merges smoothly into the flat center without a visible crease at t = 1.
// 取自 MajorVon/mpv-liquid-glass（LGPL-2.1）的 mzg_profile。
float lg_liq_profile(float t) {
    float s = 1.0 - clamp(t, 0.0, 1.0);
    float sq = pow(max(1.0 - s * s * s * s, 0.0), 0.25);
    float ci = sqrt(max(1.0 - s * s, 0.0));
    return mix(sq, ci, 0.12);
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

// 2026-12-26 liquid 风格的合成，移植自 MajorVon/mpv-liquid-glass（src/scripts/liquid_glass/glass/
// liquid-glass.glsl，LGPL-2.1）composite 段里 mzg_soft = 0 的 Liquid 路径：斜面高度曲线（squircle + 圆
// 透镜）求法线，按 Snell 折射（1.52）得到取景弯折，5 点取样做边缘抗锯齿，RGB 各错开一点做色散，
// 鲜艳度，轻微提亮，着色，Fresnel 边缘反光与带场景颜色的反光，受画面亮度照亮的斜面眩光和边缘高光线。
// 与原版的差别：
//   - 亮度：原版直接在输出编码上计算；这里取样（边缘处 5 点平均之后）先换到本项目的工作空间
//     （lg_in，0 = 黑，1 = 参考白），算完再换回 PQ（lg_out），所以 HDR 输出下仍然以 OSD 白位
//     （lg_white）为锚点。
//   - 原版的 mzg_hdr 分支（反光/眩光按 1+能量 压缩、亮度 × 0.65）在这里是：能量按参考白封顶，
//     PQ 输出时眩光 × 0.65。
//   - 原版给控件（开关、按钮）叠的第二层「控制玻璃」（MZG_ACC_S、MZG_CLEAR）没有移植，
//     本项目的按钮是各自独立的底板。
//   - 自动压暗底色（lg_autodim）是本项目的功能，接在着色之后；底板（含高光）不超过参考白。
vec4 lg_liquid(vec4 c, vec2 p, bool pq, float wn) {
    const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
    // 原版的单位：屏幕高度的 0.14%，至少 0.25 px（1080p 约 1.5 px）
    float u = max(0.0014 * HOOKED_size.y, 0.25);

    LgSurf surface = lg_liq_surface(p);
    vec4 material = surface.material;
    float d = surface.distance_px;
    float alpha = material.x, menu = material.y, plate_dim = material.w;
    if (d > 48.0 * u)
        return c;

    // 2026-12-26: 液态风格不画外圈投影。实测参考项目 Liquid 主题的投影（偏移 8、sigma 18 布局 px）
    // 在亮画面下紧贴底板处仍压暗约 14%，并向外的 48 布局 px 内都能量到；用户要的是底板外看不到一圈阴影，
    // 所以整段去掉外投影，底板外只保留 0.5 px 抗锯齿过渡，包围盒边缘不会留下被切断的暗框或硬边
    // （classic 风格的投影保持原样）。
    if (d >= 0.5)
        return c;

    float bezel = max(material.z * (1.0 + 0.35 * lg_lens) * (1.0 + 0.25 * menu), 0.5);
    float depth = max(-d, 0.0);
    float t_raw = depth / max(bezel, 1.0);
    float t = clamp(t_raw, 0.0, 1.0);
    vec2 n = vec2(0.0, -1.0);
    if (t_raw < 1.45 && lg_lens > 0.0) {
        vec2 dx = vec2(1.0, 0.0);
        vec2 grad = vec2(lg_liq_sdf(p + dx) - lg_liq_sdf(p - dx),
                         lg_liq_sdf(p + dx.yx) - lg_liq_sdf(p - dx.yx));
        if (dot(grad, grad) > 1e-8) n = normalize(grad);
    }
    float slope_3d = 0.0;
    float h_prof = 1.0;
    if (t < 1.0 && lg_refract > 0.001) {
        float xc = clamp(t, 0.025, 0.995);
        h_prof = lg_liq_profile(xc);
        float dt = 0.004;
        float dh_dt = (lg_liq_profile(min(xc + dt, 1.0)) - lg_liq_profile(max(xc - dt, 0.0))) / (2.0 * dt);
        // Smooth C2 shoulder feather so refraction slope eases cleanly to 0 at t = 1
        float shoulder = smoothstep(1.0, 0.62, t);
        slope_3d = clamp(abs(dh_dt) * 1.60 * mix(0.4, 1.25, clamp(lg_refract, 0.0, 1.8)) * mix(1.0, shoulder, 0.35), 0.0, 3.8);
    }

    vec3 N3 = normalize(vec3(n * slope_3d, 1.0));
    vec3 R = refract(vec3(0.0, 0.0, -1.0), N3, 1.0 / 1.52);
    // Match the untouched picture at the silhouette before bending further into the glass.
    float edge_ease = smoothstep(0.0, 0.24, t);
    float slab = (1.7 * bezel) * (0.25 + 0.75 * h_prof) * edge_ease * lg_refract;
    vec2 bend_v = (lg_refract > 0.001) ? ((R.xy / max(-R.z, 0.12)) * slab * alpha * lg_lens) : vec2(0.0);
    float bend_max = 1.6 * bezel;
    float bend_len = length(bend_v);
    if (bend_len > bend_max)
        bend_v *= (bend_max / bend_len);

    // 原版 Liquid 的底色：原图与 270 行模糊层（本项目的 LGC）按 lg_blur 混合，画面仍然清楚
    vec2 face = p + surface.body_ray * (smoothstep(0.0, 1.25, t_raw) * alpha * lg_lens * lg_refract);
    vec2 q0 = clamp((face + bend_v) / HOOKED_size, vec2(0.0), vec2(1.0));
    vec3 g;
    float tap_blend = smoothstep(0.15 * u, 1.60 * u, bend_len);
    if (lg_lens > 0.0 && tap_blend > 0.001) {
        vec2 tang = vec2(n.y, -n.x) * (bend_len * tap_blend);
        float rs = (0.04 + 0.07 * (1.0 - t)) * tap_blend;
        const float lat[5] = float[5](-0.36, 0.18, 0.0, -0.18, 0.36);
        const float wts[5] = float[5](0.14, 0.22, 0.28, 0.22, 0.14);
        float d_off = 0.18 * lg_disp * tap_blend;
        g = vec3(0.0);
        for (int i = 0; i < 5; i++) {
            float rad = 1.0 + float(i - 2) * rs;
            vec2 step_v = bend_v * rad + tang * lat[i];
            vec2 qc = clamp((face + step_v) / HOOKED_size, vec2(0.0), vec2(1.0));
            vec2 qr = clamp((face + step_v * (1.0 - d_off)) / HOOKED_size, vec2(0.0), vec2(1.0));
            vec2 qb = clamp((face + step_v * (1.0 + d_off)) / HOOKED_size, vec2(0.0), vec2(1.0));
            vec3 sh = HOOKED_tex(qc).rgb, sr = HOOKED_tex(qr).rgb, sb = HOOKED_tex(qb).rgb;
            g += wts[i] * vec3(mix(sr.r, LGC_tex(qr).r, 0.75 * lg_blur), mix(sh.g, LGC_tex(qc).g, 0.75 * lg_blur),
                mix(sb.b, LGC_tex(qb).b, 0.75 * lg_blur));
        }
        if (pq) g = lg_in(g, wn);
    } else {
        vec3 sh = HOOKED_tex(q0).rgb, bl = LGC_tex(q0).rgb;
        g = mix(sh, bl, 0.75 * lg_blur);
        if (pq) g = lg_in(g, wn);
    }

    // 周围画面的亮度（从模糊层量，环境光）
    vec2 o = 10.0 * LGC_pt;
    vec3 surround = (LGC_tex(q0).rgb
                   + LGC_tex(clamp(q0 + vec2(o.x, 0.0), vec2(0.0), vec2(1.0))).rgb
                   + LGC_tex(clamp(q0 - vec2(o.x, 0.0), vec2(0.0), vec2(1.0))).rgb
                   + LGC_tex(clamp(q0 + vec2(0.0, o.y), vec2(0.0), vec2(1.0))).rgb
                   + LGC_tex(clamp(q0 - vec2(0.0, o.y), vec2(0.0), vec2(1.0))).rgb) / 5.0;
    if (pq) surround = lg_in(surround, wn);

    // 鲜艳度：参考项目「液态」主题运行时下发的 vib 是 1.00（clear / regular 都是），不额外加饱和
    float l = dot(g, luma);
    g = clamp(mix(vec3(l), g, lg_vib), 0.0, 1.0);

    // Liquid 模式不加暗色罩层，只保留一点晶体般的提亮
    float under = dot(surround, luma);
    float under_c = clamp(under, 0.0, 1.0);
    if (lg_tone > 0.001) {
        g = g + lg_tone * 0.048 * (1.0 - under_c * 0.72) * vec3(0.95, 0.98, 1.0);
    }

    // 2026-12-26: 玻璃体不再叠暗色着色。参考项目「液态」主题（theme.lua registry liquid-glass）的
    // glass_opacity / menu_glass_opacity 都是 0，运行时发给着色器的 mzg_tint_a / mzg_tint_a_m 实测为 0.00
    // （MATERIALS 表里的 12%/24% 当前 shader.lua 并未使用）；原先叠 24% 暗色是底板发灰、不够透的主因之一。

    // 2026-12-26: 自动压暗底色（本项目的功能）：亮画面下把玻璃体压深，保证白色文字可读。
    // HDR/PQ 下同样以 lg_white 为锚点。参考项目的压暗（ACC）在 Liquid 模式下只作用于控件的第二层玻璃，
    // 与这里不重复。
    float dim_amt = 0.0;
    if (lg_autodim == 1) {
        vec4 acc = LG_ACC_S_tex(clamp(p / HOOKED_size, vec2(0.0), vec2(1.0)));
        float drive = clamp(max(mix(acc.r, acc.g, 0.55), acc.r * 1.15), 0.0, 1.0);
        dim_amt = smoothstep(0.08, 0.85, drive);
        g *= 1.0 - 0.38 * dim_amt;
    }

    // 从斜面外侧多取一圈画面：Fresnel 反光和环境眩光从这里过渡到透明中心
    float fres = (0.04 + 0.96 * pow(max(1.0 - clamp(N3.z, 0.0, 1.0), 0.0), 3.0))
               * smoothstep(1.25, 0.0, t_raw) * lg_fresnel * alpha * lg_lens;
    vec3 spec_col = vec3(1.0);
    float illumination = 0.0;
    if (lg_lens > 0.0 && t_raw < 1.45) {
        vec2 rq = clamp((p + n * (depth * 1.6 + bezel * 0.38)) / HOOKED_size, vec2(0.0), vec2(1.0));
        vec3 eh = HOOKED_tex(rq).rgb, ec = LGC_tex(rq).rgb;
        vec3 env = mix(eh, ec, 0.35);
        if (pq) env = lg_in(env, wn);
        float energy = clamp(dot(env, luma), 0.0, 1.0);
        illumination = mix(0.07, 1.0, smoothstep(0.02, 0.74, energy)) * (1.0 - smoothstep(0.55, 1.45, t_raw));
        spec_col = mix(env, vec3(1.0), 0.30);
        env = mix(env, vec3(1.0), 0.12) * 1.05;
        g = mix(g, env, clamp(fres * 0.80, 0.0, 0.62));
    }

    // 接触边缘的一点点暗边
    if (lg_shadow > 0.0) {
        float contact = exp(-depth / max(2.2 * u, 1.0)) * alpha * lg_lens * 0.06 * lg_shadow;
        g *= 1.0 - contact;
    }

    // 固定的光源照出斜面：宽而柔和的肩部，加上窄而锐的外缘高光线
    vec2 L = normalize(vec2(-0.55, -0.83));
    float f_dir = dot(n, L);
    float glare_boost = (pq ? 0.65 : 1.0) * illumination;

    float ang_glare = pow(max(f_dir, 0.0), 2.4) + 0.55 * pow(max(-f_dir, 0.0), 2.4);
    float geo_glare = exp(-depth / max(0.50 * bezel, 1.0)) * (1.0 - smoothstep(0.85, 1.45, t_raw));
    float gla = clamp(ang_glare * geo_glare * 0.65 * alpha * lg_lens * glare_boost, 0.0, 0.85);
    g = g * (1.0 + gla * 0.45) + spec_col * gla * 0.28;

    float rim_ang = mix(0.08, 1.0, pow(abs(f_dir), 1.8)) * (f_dir >= 0.0 ? 1.0 : 0.60);
    float rim_w_sharp = max(0.80 * u, 0.65);
    float rim_x = (depth - 0.80 * u) / rim_w_sharp;
    float line = exp(-0.5 * rim_x * rim_x);
    g = mix(g, spec_col, clamp(line * rim_ang * 0.78 * alpha * lg_lens * glare_boost, 0.0, 0.88));

    // 底板（含高光线）不超过参考白（= OSD 白字锚点），画面里高于参考白的高光不会把底板顶得比白字亮
    g = min(g, vec3(1.0));
    // 自动压暗开启时：亮画面下把整块底板压在白字亮度以下
    if (lg_autodim == 1) g = min(g, vec3(mix(1.0, 0.82, dim_amt)));
    // 2026-12-26: 被压暗的上一级菜单（lg_Nd = 压暗比例）：把玻璃合成结果（折射取景、边缘高光、斜面、
    // Fresnel、提亮）整体按比例变暗一点，玻璃质感原样保留；其余底板 lg_Nd = 0，像素不变。
    if (plate_dim > 0.0) g *= 1.0 - plate_dim;
    float m = clamp(0.5 - d, 0.0, 1.0) * lg_strength * alpha;
    return vec4(mix(c.rgb, pq ? lg_out(g, wn) : g, m), c.a);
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
    bool pq = lg_pq == 1;
    float wn = max(lg_pq_nits(lg_white), 1e-6); // reference white in nits (PQ output only)
    if (lg_style == 1) return lg_liquid(c, p, pq, wn);

    float alpha, kind, rad, cy;
    float d = lg_sdf_a(p, alpha, kind, rad, cy);
    if (d > 48.0 * u) return c;

    if (d > 0.0) {
        // the shadow the glass casts: wide, soft, a little deeper over bright pictures
        if (lg_shadow > 0.0) {
            float a2, k2, r2, c2;
            float ds = lg_sdf_a(p - vec2(0.0, 9.0 * u), a2, k2, r2, c2);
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
    vec2 n = vec2(lg_sdf(p + nx.xy) - lg_sdf(p - nx.xy),
        lg_sdf(p + nx.yx) - lg_sdf(p - nx.yx));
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

    // Panels (menus) let the picture itself through: this share of the unblurred picture stays
    // visible over the blurred, darkened glass, so a large menu reads as transparent glass
    // rather than a sheet, while its rim and sheen stay at full strength
    // (2026-12-22: started at a quarter, raised to 0.45 at the user's request: more see-through)
    float m = clamp(0.5 - d, 0.0, 1.0) * lg_strength * alpha * (panel ? 0.55 : 1.0);
    // 自动压暗开启时：亮画面下把整块底板（含高光线）压在白字亮度以下，避免底板比白字亮
    if (lg_autodim == 1) g = min(g, vec3(mix(1.0, 0.82, dim_amt)));
    vec3 outc = pq ? lg_out(g, wn) : g;
    return vec4(mix(c.rgb, outc, m), c.a);
}
