// The air over a cannon too hot: what lies behind it trembles sideways, a game pixel at most.
shader_type canvas_item;
render_mode unshaded;
#include "look:beneath"
#include "look:time"

instance uniform float hot;

void fragment() {
    vec2 at = UV, off = (at - vec2(0.5, 0.8)) * vec2(2.0, 1.25);
    float near = 1.0 - dot(off, off);
    if (near <= 0.0 || hot <= 0.0) {
        discard;
    }
    vec2 pixel = 1.0 / max(vec2(abs(dFdx(at.x)), abs(dFdy(at.y))), vec2(0.00001));
    // One of the game's pixels, in the display's.
    float row = floor(at.y * 24.0);
    float sway = sin(row * 1.15 + game_time * 13.0) + 0.6 * sin(row * 0.47 - game_time * 8.0);
    float goes = clamp(round(sway * near * hot * 1.1), -1.0, 1.0);
    if (goes == 0.0) {
        discard;
    }
    vec3 seen = beneath_at(SCREEN_UV + vec2(goes * pixel.x / 26.0, 0.0) * SCREEN_PIXEL_SIZE, SCREEN_PIXEL_SIZE).rgb;
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    if (!(max(seen.r, max(seen.g, seen.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(seen, 1.0);
}
