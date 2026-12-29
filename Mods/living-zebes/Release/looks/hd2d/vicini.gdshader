// What stands between the eye and the room, out of focus: up to three things in view at a time, each a kind of the area's own - rock hung
// with roots, trunks and vines, columns, pipes and slack cables, weed, struts. Drawn small and read soft.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec4 pass_area;
#include "look:time"
uniform float calm = 0.0;
uniform float kind = 0.0;
// Each: where its middle is across the display, how wide a half of it is, how much of it shows, and what it is crooked by.
uniform vec4 c0;
uniform vec4 c1;
uniform vec4 c2;
// How far down its own depth the view has gone.
uniform float sunk = 0.0;

float dice(float n) {
    return fract(sin(n * 12.9898) * 43758.5453);
}

float wave(float y, float s) {
    return sin(y * 0.021 + s * 5.0) * 0.5 + sin(y * 0.047 + s * 11.0) * 0.32 + sin(y * 0.093 + s * 23.0) * 0.18;
}

// How far inside one of them a place is, in pixels, less than nought outside; and how it is shaded.
vec2 inside(vec2 q, vec4 c) {
    float s = c.w, x = q.x - c.x, y = q.y, w = c.y, best, tone = 0.5;
    if (kind < 0.5 || (kind > 1.5 && kind < 2.5)) {
        // Rock: a crooked column, swelling, its sides broken in steps.
        float steps = y / 24.0 + dice(s) * 3.0, which = floor(steps), goes = smoothstep(0.55, 1.0, fract(steps));
        float lean = wave(y * 0.35, s) * 16.0;
        float side = x > lean ? 1.0 : 2.0;
        best = w * (1.0 + 0.24 * wave(y, s + side)) + (mix(dice(which + s * 31.0 + side * 7.0), dice(which + 1.0 + s * 31.0 + side * 7.0), goes) - 0.5) * 15.0 - abs(x - lean);
        tone = mix(dice(which + s * 13.0), dice(which + 1.0 + s * 13.0), goes);
    } else if (kind < 1.5) {
        // A trunk, its boughs and what hangs from them.
        float lean = wave(y * 0.45, s) * 22.0;
        best = w * (0.92 + 0.22 * wave(y * 1.2, s + 2.0)) - abs(x - lean);
        float block = floor(y / 150.0);
        for (int k = -1; k <= 0; k++) {
            float b = block + float(k), from = (b + 0.2 + 0.5 * dice(b + s)) * 150.0, way = dice(b * 3.0 + s) < 0.5 ? -1.0 : 1.0;
            float u = (x - lean) * way, reach = 62.0 + 46.0 * dice(b * 7.0 + s);
            if (u > 0.0 && u < reach) {
                float bough = from + u * 0.25 + u * u * 0.006;
                best = max(best, (8.0 * (1.0 - u / reach) + 1.5) - abs(y - bough) * 0.85);
            }
        }
        float sway = sin(game_time * 0.6 * (1.0 - calm) + s * 9.0) * 5.0;
        float vine = (dice(s * 5.0) - 0.5) * 90.0 + sway * 0.6 + wave(y * 1.5, s + 4.0) * 8.0;
        best = max(best, 2.6 + 1.8 * sin(y * 0.33 + s) - abs(x - vine));
        tone = 0.5 + 0.5 * wave(y * 2.0, s);
    } else if (kind < 3.5) {
        // A pipe with its collars, a thinner one by it, and a slack cable.
        float collar = mod(y + s * 97.0, 118.0);
        best = w + (collar < 15.0 ? 6.0 : 0.0) - abs(x);
        best = max(best, w * 0.32 - abs(x - w * 1.9));
        float u = (x + w) / -120.0;
        if (u > 0.0 && u < 1.0) {
            float hang = mod(y + s * 57.0, 300.0) - (90.0 + 74.0 * (1.0 - (2.0 * u - 1.0) * (2.0 * u - 1.0)));
            best = max(best, 3.2 - abs(hang) * 0.7);
        }
        tone = collar < 15.0 ? 0.9 : 0.4;
    } else if (kind < 4.5) {
        // Weed, drawn about by the water.
        float t = game_time * (1.0 - calm);
        best = -100.0;
        for (int k = 0; k < 3; k++) {
            float f = float(k), across = (f - 1.0) * w * 1.15 + sin(y * 0.018 - t * 0.7 + s * 7.0 + f) * 13.0 + sin(y * 0.041 - t * 1.1 + f * 2.0) * 4.0;
            float leaf = abs(sin(y * 0.052 + f * 1.7 + s));
            best = max(best, w * 0.26 + leaf * 8.0 - abs(x - across));
        }
        tone = 0.6;
    } else {
        // A strut, its flanges and the bars across it.
        float bar = mod(y + s * 61.0, 74.0);
        best = max(w * 0.30 - abs(abs(x) - w * 0.8), bar < 9.0 ? w - abs(x) : (3.0 - abs(abs(x) - abs(bar - 41.0) / 33.0 * w * 0.8) * 0.8));
        tone = 0.6;
    }
    return vec2(best, tone);
}

void fragment() {
    vec2 q = UV * pass_area.zw + vec2(0.0, sunk);
    vec4 all = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        vec4 c = i == 0 ? c0 : i == 1 ? c1 : c2;
        if (c.z <= 0.0 || abs(q.x - c.x) > c.y + 130.0) {
            continue;
        }
        vec2 d = inside(q, c);
        float cover = smoothstep(-9.0, 10.0, d.x) * c.z;
        float lit = exp(-(d.x - 6.0) * (d.x - 6.0) / 110.0) * 0.6 * (q.x < c.x ? 1.0 : 0.35);
        all = mix(all, vec4(0.0, lit, d.y, 1.0), cover);
    }
    COLOR = vec4(all.rgb, all.a * 0.95);
}
