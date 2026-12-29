// The dial of the ship's radar: rings, a cross and the sweep with what it leaves behind it.
shader_type canvas_item;
render_mode unshaded;
#include "look:time"

instance uniform vec4 dial;

void fragment() {
    vec2 at = floor(UV * dial.x) + 0.5 - dial.x * 0.5;
    float r = length(at), whole = dial.x * 0.5 - 1.0;
    if (r > whole + 0.5) {
        discard;
    }
    float ring = (abs(r - whole) < 0.6 || abs(r - whole * 0.62) < 0.5 || abs(r - whole * 0.3) < 0.5) ? 0.5 : 0.0;
    float cross_ = (abs(at.x) < 0.6 || abs(at.y) < 0.6) ? 0.22 : 0.0;
    float turn = fract(atan(at.y, at.x) / TAU - game_time * 0.28);
    float sweep = pow(turn, 7.0) * 0.55;
    float blip = 0.0;
    for (int i = 0; i < 4; i++) {
        float n = float(i), a = n * 2.1 + 0.6, d = whole * (0.35 + 0.15 * n);
        vec2 p = floor(vec2(cos(a), sin(a)) * d) + 0.5;
        float ago = fract(a / TAU - game_time * 0.28);
        blip = max(blip, (max(abs(at.x - p.x), abs(at.y - p.y)) < 1.1 ? 1.0 : 0.0) * pow(ago, 2.0));
    }
    float v = floor(max(max(ring, cross_), sweep) * 8.0 + 0.5) / 8.0;
    COLOR = vec4(mix(vec3(0.02, 0.10, 0.08), vec3(0.25, 0.95, 0.62), v) + vec3(0.9, 0.7, 0.2) * blip, dial.y);
}
