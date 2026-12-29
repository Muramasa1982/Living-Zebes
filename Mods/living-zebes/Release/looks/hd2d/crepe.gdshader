// A boss coming apart: cracks that run over its own picture from a few places, white hot within and ember at their rims, wider as it goes.
shader_type canvas_item;
render_mode unshaded;

uniform float crepe = 0.0;
// How far they have run, from nought to one; what they are crooked by; and where the picture stands in the room.
instance uniform vec4 run;

varying vec4 tint;
varying vec2 place;

void vertex() {
    tint = COLOR;
    place = VERTEX;
}

vec2 dice2(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.xx + q.yz) * q.zy);
}

// How far a place lies from the edge between the two nearest cells of a crooked net.
float net(vec2 p) {
    vec2 i = floor(p), f = fract(p), nearest = vec2(0.0), off = vec2(0.0);
    float least = 8.0;
    for (int k = 0; k < 9; k++) {
        vec2 g = vec2(float(k % 3), float(k / 3)) - 1.0, r = g + dice2(i + g) - f;
        float d = dot(r, r);
        if (d < least) {
            least = d;
            nearest = r;
            off = g;
        }
    }
    least = 8.0;
    for (int k = 0; k < 25; k++) {
        vec2 g = off + vec2(float(k % 5), float(k / 5)) - 2.0, r = g + dice2(i + g) - f;
        if (dot(nearest - r, nearest - r) > 0.00001) {
            least = min(least, dot(0.5 * (nearest + r), normalize(r - nearest)));
        }
    }
    return least;
}

void fragment() {
    if (textureLod(TEXTURE, UV, 0.0).a < 0.5) {
        discard;
    }
    // Held to the picture, so that they go with it as it moves.
    vec2 p = floor(place - run.zw) + 0.5;
    float wander = dice2(floor(p / 5.0) + run.y).x * 1.4;
    float edge = net((p + run.y * 7.0 + vec2(wander, -wander)) / 19.0) * 19.0;
    // Where they have got to: each part of it a little sooner or later than the next.
    float when = dice2(floor(p / 23.0) + run.y * 3.0).x * 0.62 + 0.10;
    float open = clamp((run.x - when) / 0.30, 0.0, 1.0);
    float wide = 0.4 + open * (0.45 + 0.9 * run.x * run.x);
    if (open <= 0.0 || edge > wide + 1.3) {
        discard;
    }
    float hot = 1.0 - smoothstep(wide - 0.5, wide + 0.1, edge);
    COLOR = vec4(mix(tint.rgb * vec3(0.85, 0.34, 0.12), mix(tint.rgb, vec3(1.0, 0.97, 0.86), 0.35 + 0.6 * run.x), hot), (hot > 0.5 ? 1.0 : 0.7) * open * tint.a);
}
