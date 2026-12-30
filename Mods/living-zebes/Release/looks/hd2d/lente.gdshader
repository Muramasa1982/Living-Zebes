// The whole room as it is seen: a glow about what shines of itself, the area's colours, and a strong blow's colour over all of it for a
// moment. What is worked out is worked out a pixel of the game's at a time.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 view;
uniform float bagliore = 0.0;
uniform float colore = 0.0;
uniform float tinta = 0.0;
// What the area's shade and its light lean to, and how much colour it keeps.
uniform vec3 shade = vec3(1.0);
uniform vec3 shine = vec3(1.0);
uniform float keeps = 1.0;
// The blow: its colour, how much of it is left, where it was and how far its own light reaches.
uniform vec3 blow = vec3(1.0);
uniform vec4 blow_at = vec4(0.0);

varying vec2 at;

void vertex() {
    at = VERTEX;
}

// What of a colour shines: the bright, and of that the vivid more than the pale, so that mist does not.
vec3 shines(vec3 c) {
    float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b));
    float vivid = (most - least) / max(most, 0.001);
    return c * smoothstep(0.30, 0.64, most) * (0.10 + 0.30 * smoothstep(0.72, 0.95, most) + 0.90 * smoothstep(0.20, 0.55, vivid));
}

void fragment() {
    vec2 per = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
    vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
    vec2 p = floor(at) + 0.5;
    // As the eye does, it takes less in where a wide part of the room is bright, as mist in a shot's light: what is small and bright in it,
    // a shot or whoever stands there, keeps its own.
    if (bagliore + colore > 0.0) {
        vec3 about = textureLod(screen, SCREEN_UV, max(log2(abs(per.x) / SCREEN_PIXEL_SIZE.x * 9.0), 0.0)).rgb;
        float bright = max(about.r, max(about.g, about.b)), own = max(c.r, max(c.g, c.b));
        // Its colour is kept, and so is whatever stands out of that light.
        c *= 1.0 - smoothstep(0.34, 0.95, bright) * 0.42 * (1.0 - smoothstep(0.0, 0.22, own - bright)) * (1.0 - smoothstep(0.70, 0.90, min(c.r, min(c.g, c.b))));
    }
    if (bagliore > 0.0) {
        vec2 middle = SCREEN_UV + (p - at) * per;
        // Seven readings, each of some four of the game's pixels: here, and about here.
        float wide = max(log2(abs(per.x) / SCREEN_PIXEL_SIZE.x * 2.0), 0.0);
        vec3 sum = shines(textureLod(screen, middle, wide).rgb) * 1.3;
        float all = 1.3;
        for (int i = 0; i < 6; i++) {
            float turn = float(i) * 1.0472 + 0.26;
            sum += shines(textureLod(screen, middle + vec2(cos(turn), sin(turn)) * 6.0 * per, wide + 0.35).rgb) * 0.62;
            all += 0.62;
        }
        vec3 glow = sum / all * bagliore * 2.4;
        // Never so much that what stands in it is lost.
        glow = 0.40 * (1.0 - exp(-glow / 0.40));
        vec3 left = vec3(1.0) - min(c, vec3(1.0));
        c += glow * left * left;
    }
    float light = dot(c, vec3(0.3, 0.59, 0.11));
    if (colore > 0.0) {
        vec3 g = mix(vec3(light), c, keeps) * mix(shade, shine, smoothstep(0.02, 0.55, light));
        g = mix(g, g * g * (3.0 - 2.0 * g), 0.16);
        vec2 off = (at - view.xy) / max(view.zw, vec2(1.0)) - 0.5;
        g *= 1.0 - 0.20 * smoothstep(0.42, 0.78, length(off * vec2(1.0, 0.9)));
        c = mix(c, g, colore);
    }
    if (blow_at.w > 0.0) {
        float near = exp(-dot(p - blow_at.xy, p - blow_at.xy) / max(blow_at.z * blow_at.z, 1.0));
        vec3 toned = blow * (light * 1.25);
        c = mix(c, toned, blow_at.w * 0.62) * (1.0 - blow_at.w * 0.40 * (1.0 - near)) + blow * near * blow_at.w * 0.20;
    }
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    if (!(max(c.r, max(c.g, c.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(c, 1.0);
}
