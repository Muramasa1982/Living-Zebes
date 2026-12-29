// A puff of acid's cloud: round and ragged, in whole pixels, thinner towards its edge in steps.
shader_type canvas_item;
render_mode unshaded;

// How wide it is, how much of it is left, and its own chance.
instance uniform vec3 puff;
instance uniform vec2 corner;

varying vec4 tint;
varying highp vec2 place;

void vertex() {
    tint = COLOR;
    place = VERTEX;
}

float dice(vec2 at) {
    vec3 p = fract(vec3(at.xyx) * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

void fragment() {
    vec2 at = (floor(place - corner) + 0.5) / puff.x * 2.0 - 1.0;
    float turn = atan(at.y, at.x);
    float edge = 0.78 + 0.13 * sin(turn * 3.0 + puff.z * 40.0) + 0.09 * sin(turn * 5.0 - puff.z * 23.0);
    float thick = (edge - length(at)) / edge;
    if (thick <= 0.0) {
        discard;
    }
    float how = thick * 1.5 * puff.y + (dice(floor(place) + floor(puff.z * 99.0)) - 0.5) * 0.18;
    float step_ = how > 0.55 ? 0.5 : how > 0.3 ? 0.32 : how > 0.1 ? 0.16 : 0.0;
    if (step_ == 0.0) {
        discard;
    }
    COLOR = vec4(tint.rgb * (0.7 + 0.3 * step_ / 0.5), step_);
}
