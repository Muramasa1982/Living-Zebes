// The air over what the display shows, worked out a cell for some two or three pixels and only read by the two layers that draw it: the
// mist behind the room (r), the thin mist before it (g) and the light that slants through it (b). All of it is soft, and loses nothing.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "look:time"
#include "look:noise"

uniform vec4 pass_area;
uniform vec4 view;
uniform float lean = 0.45;
uniform float wavers = 0.0;
uniform float from_below = 0.0;
uniform float calm = 0.0;

float bank(vec2 p) {
    // Bent by a slower noise, so that it curls and does not lie in bands.
    p += (vec2(noise(p * 0.9 + 3.1), noise(p * 0.9 + 17.7)) - 0.5) * 1.3;
    return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 19.1) * 0.15;
}

void fragment() {
    vec2 at = pass_area.xy + UV * pass_area.zw;
    float t = game_time * (1.0 - calm);
    // A share of the view's own movement given back: further banks move less across the display.
    vec2 far = (at - view.xy * 0.75) * vec2(0.0095, 0.0135) + vec2(t * 0.012, 0.0);
    vec2 mid = (at - view.xy * 0.45) * vec2(0.0145, 0.021) + vec2(-t * 0.021, t * 0.004);
    float mist = smoothstep(0.32, 0.8, bank(far)) * 0.6 + smoothstep(0.38, 0.82, bank(mid + 31.0)) * 0.55;

    vec2 on = (at - view.xy) / max(view.zw, vec2(1.0));
    vec2 p = (at + view.xy * 0.3) * vec2(0.011, 0.024) + vec2(t * 0.045, t * 0.006);
    float near = noise(p) * 0.6 + noise(p * 2.3 + vec2(3.7, 11.0)) * 0.4;

    float height = mix(on.y, 1.0 - on.y, from_below);
    // Across the beams: they belong to the room, and slide a little more slowly than it.
    float across = (at.x - view.x * 0.35) + (at.y - view.y * 0.35) * lean * mix(1.0, -1.0, from_below);
    across += wavers * sin(at.y * 0.05 + t * 0.9) * 5.0;
    float wide = noise(vec2(across * 0.021, t * 0.05));
    float fine = noise(vec2(across * 0.075 + 40.0, t * 0.09));
    float ray = smoothstep(0.45, 0.95, wide) * (0.45 + 0.55 * fine);
    float dust = 0.72 + 0.28 * noise(at * 0.06 + vec2(t * 0.25, -t * 0.12));
    float falls = pow(clamp(1.0 - height, 0.0, 1.0), 1.35);
    COLOR = vec4(mist, smoothstep(0.48, 0.95, near), ray * falls * dust, 1.0);
}
