// The air in the field under the ship: what lies behind it bends sideways by whole pixels of the game, in waves that go down.
shader_type canvas_item;
render_mode unshaded;
#include "look:beneath"
#include "look:time"

// How strong the field is, how large the rect is in the game's pixels, and how far each engine lies from its middle.
instance uniform vec4 field;

void fragment() {
    vec2 size = field.yz, at = floor(UV * size);
    float mid = size.x * 0.5, off = min(abs(at.x - mid - field.w), abs(at.x - mid + field.w)), down = at.y / size.y;
    float wide = 26.0 + 22.0 * down, near = clamp(1.0 - off / wide, 0.0, 1.0) * smoothstep(0.0, 0.12, down) * (1.0 - 0.35 * down);
    if (near <= 0.0) {
        discard;
    }
    float wave = sin(at.y * 0.62 - game_time * 9.0) + 0.55 * sin(at.y * 0.27 + at.x * 0.09 - game_time * 5.3);
    float goes = clamp(round(wave * near * field.x), -3.0, 3.0), sinks = clamp(round(sin(at.x * 0.31 + game_time * 7.0) * near * (field.x - 0.9)), -1.0, 1.0);
    if (goes == 0.0 && sinks == 0.0) {
        discard;
    }
    vec2 one = SCREEN_PIXEL_SIZE / max(vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))) * size, vec2(0.0001));
    vec3 seen = beneath_at(SCREEN_UV + vec2(goes, sinks) * one, SCREEN_PIXEL_SIZE).rgb;
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    if (!(max(seen.r, max(seen.g, seen.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(seen * (1.0 + 0.10 * near) + vec3(0.01, 0.03, 0.045) * near * min(field.x, 2.0), 1.0);
}
