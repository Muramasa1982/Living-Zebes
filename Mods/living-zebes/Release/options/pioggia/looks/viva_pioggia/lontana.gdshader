// Rain far off behind the room: short streaks a pixel wide, two or three down each column, leaning a little on the wind.
shader_type canvas_item;
render_mode unshaded;
#include "look:time"
uniform vec4 view;
uniform vec4 light_shining = vec4(1.0);
uniform float far_lit = 0.5;
uniform float flash = 0.0;

varying vec2 place;

void vertex() {
    place = VERTEX;
}

float chance(vec2 of) {
    return fract(sin(dot(of, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
    // It goes by at a third of the room's pace.
    vec2 at = floor(place - view.xy * 0.7);
    float shown = 0.0;
    for (int i = 0; i < 3; i++) {
        float own = chance(vec2(at.x, float(i)));
        float round_of = 236.0 + floor(own * 90.0);
        float fell = floor(game_time * 230.0 * (0.85 + 0.3 * chance(vec2(float(i) + 7.0, at.x))) + own * 977.0);
        float back = mod(fell - at.y, round_of);
        if (back < 5.0) {
            shown = max(shown, 1.0 - back * 0.19);
        }
    }
    vec4 colour = mix(vec4(0.7, 0.76, 0.92, 0.65), vec4(0.94, 0.96, 1.0, 0.95), flash);
    COLOR = vec4(colour.rgb / (1.0 + (light_shining.r - 1.0) * far_lit), colour.a * shown * step(0.02, shown));
}
