// The two layers of the mist as they are seen, worked out once for each pixel of the game's and not for each of the display's: how much of
// it lies behind all that stands in the room and how light it is there (r, g), and the same of what lies before it (b, a). Two banks in
// each, one further off than the other, so that she goes through its midst, in puffs, light on their tops and dark beneath, where what
// lies over them keeps the light out.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "look:noise"
#include "look:time"

uniform vec4 pass_area;
uniform vec4 view;
uniform sampler2D pass_nebbia : filter_linear, repeat_disable;
uniform vec4 pass_nebbia_area;
uniform float much_behind = 0.0;
uniform float much_before = 0.0;
uniform float calm = 0.0;

vec4 mist(vec2 p) {
    return texture(pass_nebbia, (p - pass_nebbia_area.xy) / max(pass_nebbia_area.zw, vec2(1.0)));
}

// Round tops, and creases between them.
float puffs(vec2 p) {
    float a = 1.0 - abs(noise(p) * 2.0 - 1.0), b = 1.0 - abs(noise(p * 2.3 + 11.7) * 2.0 - 1.0);
    return a * 0.62 + b * 0.38;
}

vec2 layer(vec2 p, float seed, float much) {
    // The bank by her, and the one beyond it: behind her it lies further back, before her nearer to the eye.
    vec2 beyond = mix(vec2(-13.0, -1.0), vec2(21.0, -1.0), seed);
    vec4 here = mist(p);
    float there = mist(p + beyond).b;
    if (max(here.b, there) * much < 0.02) {
        return vec2(0.0);
    }
    float t = game_time * (1.0 - calm);
    float slides = mix(-0.22, 0.30, seed);
    float puff = puffs((p - here.xy * 5.0) * vec2(0.026, 0.040) + vec2(t * 0.05 + seed * 23.0, -t * 0.02));
    float puff_there = puffs((p + view.xy * slides) * mix(vec2(0.034, 0.052), vec2(0.017, 0.028), seed) + vec2(-t * 0.035 + 57.0, seed * 9.0));
    // What lies over a place keeps the light out of it.
    float over = mist(p - vec2(-3.0, 7.0)).b * 0.6 + mist(p - vec2(-6.0, 17.0)).b * 0.4;
    float lit = clamp(here.b - over, -0.3, 0.7);

    // Thin air is eaten away between the puffs, and only the thick of it is whole: so it ends above in billows, not in a haze.
    float near_bank = max(here.b * 1.75 - (1.0 - puff) * 0.85, here.b * 0.22), far_bank = max(there * 1.9 - (1.0 - puff_there) * 0.95, 0.0);
    float a = 1.0 - exp(-near_bank * 1.55 * much), b = (1.0 - exp(-far_bank * 1.3 * much)) * 0.75;
    float shade = 0.34 + 0.78 * puff + lit * 0.80 + here.a * 0.10, shade_there = mix(0.62, 0.95, seed) + 0.25 * puff_there;
    // The nearer of the two lies over the further one.
    float first = mix(a, b, seed), second = mix(b, a, seed);
    float first_shade = mix(shade, shade_there, seed), second_shade = mix(shade_there, shade, seed);
    float all = first + second * (1.0 - first);
    shade = (first * first_shade + second * (1.0 - first) * second_shade) / max(all, 0.001);
    return vec2(all, shade);
}

void fragment() {
    vec2 p = floor(pass_area.xy + UV * pass_area.zw) + 0.5;
    COLOR = vec4(layer(p, 0.0, much_behind), layer(p, 1.0, much_before));
}
