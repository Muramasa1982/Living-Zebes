// Living veins in lava and acid: bright cracks that wander and swell over a darker crust, brightest near the surface, in a few steps of
// colour laid as the game's own pictures shade.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 view;
uniform vec2 room_size;
#include "look:time"
uniform float lava = 0.0;
uniform float surface = 1000000.0;
uniform float calm = 0.0;
uniform vec3 ember = vec3(1.0, 0.36, 0.06);
uniform vec3 core = vec3(1.0, 0.88, 0.45);
uniform float hard = 1.0;
uniform vec4 player_body;

varying vec2 at;

void vertex() {
    at = VERTEX;
}

const float LAID[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float dice(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How near a vein lies, from nought to one at its middle.
float vein(vec2 p, float wide) {
    vec2 bent = p + (vec2(noise(p * 1.7 + 5.3), noise(p * 1.7 + 41.7)) - 0.5) * 0.9;
    return 1.0 - smoothstep(0.0, wide, abs(noise(bent) - 0.5));
}

void fragment() {
    vec2 p = floor(at) + 0.5;
    float down = p.y - floor(surface) - 3.0;
    if (down < 0.0 || any(lessThan(p, vec2(0.0))) || any(greaterThanEqual(p, room_size))) {
        discard;
    }
    float t = game_time * (1.0 - calm);
    vec2 q = p * vec2(0.026, 0.050);
    float swells = 0.55 + 0.45 * sin(t * 0.7 + noise(p * 0.011 + t * 0.06) * 9.0);
    float near = vein(q + vec2(t * 0.055, t * 0.012), 0.085), far = vein(q * 1.9 + vec2(17.0 - t * 0.03, 9.0), 0.07);
    float heat = max(near * (0.55 + 0.6 * swells), far * 0.55 * noise(p * 0.02 + 7.0 - t * 0.05) * 1.6);
    heat *= mix(0.42, 1.0, exp(-down / 46.0)) * smoothstep(0.0, 5.0, down);
    // Thinner over her, who must be made out in it.
    vec2 half_body = max(player_body.zw * 0.5, vec2(1.0));
    float clear = smoothstep(0.0, 14.0, length(max(abs(p - player_body.xy - half_body) - half_body, vec2(0.0))));
    heat *= mix(0.25, 1.0, clear);
    ivec2 cell = ivec2(p) % 4;
    float grain = (LAID[cell.y * 4 + cell.x] + 0.5) / 16.0 - 0.5;
    float step_of = floor(heat * 5.0 + 0.5 + grain * 0.9) / 5.0;
    if (step_of <= 0.0) {
        // The crust between them.
        COLOR = vec4(ember * 0.12, 0.30 * hard * lava * mix(0.3, 1.0, clear));
    } else {
        COLOR = vec4(mix(ember, core, smoothstep(0.45, 1.0, step_of)), clamp(step_of * 1.15, 0.0, 0.92) * hard * lava);
    }
}
