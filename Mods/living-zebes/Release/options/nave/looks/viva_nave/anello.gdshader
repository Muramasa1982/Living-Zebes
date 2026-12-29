// A ring of the field seen from the side: the outline of a flat oval, a pixel wide, its far side fainter, broken here and there.
shader_type canvas_item;
render_mode unshaded, blend_add;
#include "look:time"

instance uniform vec4 ring;

void fragment() {
    vec2 size = ring.xy, at = floor(UV * size) + 0.5 - size * 0.5, r = size * 0.5 - 0.5;
    float x = at.x / r.x;
    if (abs(x) >= 1.0) {
        discard;
    }
    float edge = r.y * sqrt(1.0 - x * x), out_of = abs(abs(at.y) - edge);
    if (out_of > 0.55 && !(abs(x) > 0.93 && abs(at.y) <= edge + 0.5)) {
        discard;
    }
    float broken = step(0.18, fract(sin(floor(at.x / 5.0) * 12.99 + ring.w * 3.1 + floor(game_time * 12.0)) * 4375.5));
    COLOR = vec4(mix(vec3(0.25, 0.65, 1.0), vec3(0.75, 0.97, 1.0), 1.0 - abs(x)), ring.z * broken * (at.y < 0.0 ? 0.45 : 1.0));
}
