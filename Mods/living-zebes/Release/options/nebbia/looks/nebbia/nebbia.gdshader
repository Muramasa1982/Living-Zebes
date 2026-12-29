// The mist over what the display shows, all of it in one picture: how the air moves in each cell, across and down in the room's pixels an
// update (r, g), how thick the mist is there (b), carried along that flow and slowly gathering again as the place has it, thickest over
// the ground; and how lately it was stirred, for the light on its edges (a). Drawn once a frame, however many updates have passed.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "look:solid"
#include "look:noise"
#include "look:time"

uniform sampler2D last : filter_linear, repeat_disable;
uniform vec4 pass_area;
uniform vec4 last_area;
uniform int steps;
uniform vec2 room_size = vec2(100000.0);
// What moves: where, and how far an update; and how far about it the air is dragged. A reach of nought is none.
uniform vec4 m0; uniform vec4 m1; uniform vec4 m2; uniform vec4 m3; uniform vec4 m4; uniform vec4 m5; uniform vec4 m6; uniform vec4 m7;
uniform vec4 g0; uniform vec4 g1;
// What beats the air: from where, and which way and how hard; and half as wide as it is. A width of nought is none.
uniform vec4 w0; uniform vec4 w1; uniform vec4 w2; uniform vec4 w3; uniform vec4 w4; uniform vec4 w5;
uniform vec4 s0; uniform vec2 s1;
// Her body, a tall thing among round ones, about the first of them.
uniform vec4 player_body;
// What burst on this update: where, how far it reaches and how hard it drives the air out.
uniform vec4 b0; uniform vec4 b1; uniform vec4 b2;

// How high it stands over the ground, in pixels; how much of it lies everywhere; how fast it gathers again; the row of the water's face.
uniform float tall = 56.0;
uniform float everywhere = 0.15;
uniform float gathers = 0.0085;
uniform float water = 1000000.0;
uniform float calm = 0.0;
uniform float begun = 0.0;
// How the heat of the ground sends it up, in slow columns.
uniform float heat = 0.0;
// What is solid and is no ground, for it hangs in the air (x, y, width, height): none lies on it or against it.
uniform vec4 hangs = vec4(0.0);

const vec2 CELLS = vec2(240.0, 135.0);

// What moves takes along only the air it touches: a shot or a beast is round, her body is as tall as she is. The mist is let be until
// she is upon it, and then goes round her.
vec2 dragged(vec2 flow, vec2 at, vec4 thing, float reach, vec2 body) {
    float fast = length(thing.zw);
    if (reach <= 0.0 || fast < 0.05) {
        return flow;
    }
    // Nearest to it of all the way it has just come, so that what is fast leaves a furrow and no row of holes.
    vec2 off = at - thing.xy, way = thing.zw * 1.9;
    off += way * clamp(-dot(off, way) / dot(way, way), 0.0, 1.0);
    float far = length(max(abs(off) - body, vec2(0.0)));
    if (far >= reach) {
        return flow;
    }
    float hold = 1.0 - far / reach;
    hold *= hold * min(fast * 0.9, 1.0);
    // Carried along with it, and pressed aside before it.
    vec2 aside = off - thing.zw * dot(off, thing.zw) / max(fast * fast, 0.01);
    vec2 to = thing.zw * 0.8 + aside / max(length(aside), 0.05) * fast * 0.55;
    return mix(flow, to, hold * 0.62);
}

// A beat of wings drives the air between them down, and it comes round again by both sides in two eddies that turn against each other.
vec2 beaten(vec2 flow, vec2 at, vec4 wing, float half_span) {
    float hard = length(wing.zw);
    if (half_span <= 0.0 || hard < 0.05) {
        return flow;
    }
    vec2 way = wing.zw / hard, side = vec2(-way.y, way.x);
    float apart = half_span * 0.95, core = apart * apart * 0.35 + 6.0;
    vec2 p = at - wing.xy - way * half_span * 0.9;
    float far = length(p) / (half_span * 3.0 + 12.0);
    if (far >= 1.0) {
        return flow;
    }
    vec2 a = p - side * apart, b = p + side * apart;
    vec2 turns = (vec2(-a.y, a.x) / (dot(a, a) + core) - vec2(-b.y, b.x) / (dot(b, b) + core)) * (apart * apart + core) / (2.0 * apart);
    return mix(flow, turns * hard, (1.0 - far) * (1.0 - far) * 0.45);
}

vec2 burst(vec2 flow, vec2 at, vec4 blast) {
    if (blast.z <= 0.0) {
        return flow;
    }
    vec2 off = at - blast.xy;
    float far = length(off);
    if (far >= blast.z) {
        return flow;
    }
    return flow + off / max(far, 1.0) * blast.w * (1.0 - far / blast.z);
}

// How far inside the ground a place is, from 0 at its face to 1 a tile within.
float buried(vec2 at) {
    ivec2 tiles = textureSize(look_solid, 0);
    vec2 p = at / look_tile_size - 0.5, part = fract(p);
    ivec2 c = ivec2(floor(p));
    float sum = 0.0;
    for (int k = 0; k < 4; k++) {
        ivec2 o = ivec2(k % 2, k / 2);
        float w = (o.x == 1 ? part.x : 1.0 - part.x) * (o.y == 1 ? part.y : 1.0 - part.y);
        sum += w * step(0.5, texelFetch(look_solid, clamp(c + o, ivec2(0), tiles - 1), 0).r);
    }
    return smoothstep(0.55, 1.0, sum);
}

bool solid_at(ivec2 c, ivec2 tiles) {
    return texelFetch(look_solid, clamp(c, ivec2(0), tiles - 1), 0).r > 0.5;
}

// How open the air is here: mist lies in rooms, and neither in the cracks between blocks nor over the ceiling of a room.
float open_air(ivec2 tile, ivec2 tiles) {
    float to_left = 7.0, to_right = 7.0;
    for (int i = 1; i <= 6; i++) {
        if (to_left > 6.5 && solid_at(tile - ivec2(i, 0), tiles)) {
            to_left = float(i);
        }
        if (to_right > 6.5 && solid_at(tile + ivec2(i, 0), tiles)) {
            to_right = float(i);
        }
    }
    float open = smoothstep(2.0, 7.0, to_left + to_right - 1.0);
    // Between the top of the room and what lies right under it there is nowhere to stand.
    float ground = texelFetch(look_solid, clamp(tile, ivec2(0), tiles - 1), 0).b;
    return open * (solid_at(ivec2(tile.x, 0), tiles) || ground <= 0.0 ? 1.0 : smoothstep(2.5, 5.5, ground));
}

float laid(vec2 at) {
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        return 0.0;
    }
    ivec2 tiles = textureSize(look_solid, 0);
    ivec2 tile = clamp(ivec2(floor(at / look_tile_size)), ivec2(0), tiles - 1);
    // The ground under here, each column's running into the next one's, so that no edge of a tile shows.
    float across = at.x / look_tile_size - 0.5, low = 0.0, all = 0.0;
    int first = int(floor(across));
    for (int i = -1; i <= 2; i++) {
        vec4 there = texelFetch(look_solid, ivec2(clamp(first + i, 0, tiles.x - 1), tile.y), 0);
        float ground = there.r > 0.5 ? float(tile.y) : there.b;
        float high = ground * float(look_tile_size) - at.y;
        float share = max(1.0 - abs(across - float(first + i)) / 2.0, 0.0);
        share *= share * (3.0 - 2.0 * share);
        // A wall or a ceiling is no ground to lie on: only what has air over it is.
        if (there.r > 0.5 && tile.y > 0 && texelFetch(look_solid, ivec2(clamp(first + i, 0, tiles.x - 1), tile.y - 1), 0).r > 0.5) {
            continue;
        }
        // Ground is wide: a ledge or a stone that hangs in the air holds no bank.
        int row = int(ground), column = clamp(first + i, 0, tiles.x - 1);
        float broad = 0.0;
        for (int k = 1; k <= 3; k++) {
            ivec2 l = ivec2(column - k, row), r = ivec2(column + k, row);
            broad += (solid_at(l, tiles) && !solid_at(l - ivec2(0, 1), tiles) ? 1.0 : 0.0) + (solid_at(r, tiles) && !solid_at(r - ivec2(0, 1), tiles) ? 1.0 : 0.0);
        }
        broad = smoothstep(1.3, 3.8, broad);
        low += share * broad * (ground <= 0.0 && there.r < 0.5 ? 0.0 : exp(-max(high, 0.0) / tall * 1.7));
        all += share;
    }
    low /= max(all, 0.0001);
    if (hangs.z > 0.0 && at.y < hangs.y + hangs.w) {
        vec2 off = max(abs(at - hangs.xy - hangs.zw * 0.5) - hangs.zw * 0.5, vec2(0.0));
        low *= smoothstep(0.0, 70.0, length(off * vec2(1.0, 0.6)));
    }
    float t = game_time * (1.0 - calm);
    vec2 p = at * vec2(0.016, 0.026) + vec2(t * 0.09, 0.0);
    p += (vec2(noise(p * 0.8 + 3.1), noise(p * 0.8 + 17.7)) - 0.5) * 1.6;
    float banks = noise(p) * 0.55 + noise(p * 2.2 + vec2(t * 0.05, 7.3)) * 0.3 + noise(p * 4.6 + 19.1) * 0.15;
    float much = (low * 1.25 + everywhere) * (0.35 + 0.65 * smoothstep(0.22, 0.66, banks));
    much *= (1.0 - 0.8 * buried(at)) * open_air(tile, tiles);
    return at.y > water ? much * 0.4 : much;
}

void fragment() {
    vec2 at = pass_area.xy + UV * pass_area.zw;
    float n = float(max(steps, 1));
    vec2 span = max(last_area.zw, vec2(1.0)), cell = 1.0 / CELLS;
    // Where the view has moved, what was worked out moves the other way; what comes into view is still.
    vec2 was = (at - last_area.xy) / span;
    vec2 from = was - texture(last, was).xy * n / span;
    bool outside = begun < 0.5 || any(lessThan(from, vec2(0.0))) || any(greaterThan(from, vec2(1.0)));
    vec4 kept = outside ? vec4(0.0) : texture(last, from);
    vec2 flow = kept.xy;
    float heaps = 0.0;
    if (!outside) {
        // Air piles up nowhere: where it would, it is turned aside, so that it curls about what goes through it.
        vec4 e = texture(last, from + vec2(cell.x, 0.0)), w = texture(last, from - vec2(cell.x, 0.0));
        vec4 s = texture(last, from + vec2(0.0, cell.y)), u = texture(last, from - vec2(0.0, cell.y));
        vec2 se = texture(last, from + cell).xy, nw = texture(last, from - cell).xy;
        vec2 ne = texture(last, from + vec2(cell.x, -cell.y)).xy, sw = texture(last, from + vec2(-cell.x, cell.y)).xy;
        // Neighbouring air drags on it, which keeps it from breaking up in combs.
        vec4 about = (e + w + s + u) * 0.25;
        flow = mix(flow, about.xy, 0.22);
        kept.b = mix(kept.b, about.b, 0.10);
        heaps = ((e.x - w.x) / (2.0 * cell.x * span.x) + (s.y - u.y) / (2.0 * cell.y * span.y)) * n;
        // Where it was stirred it goes on turning over in small eddies, and what was thrown up over its bed sinks back.
        float t = game_time * (1.0 - calm);
        vec2 q = at * 0.055 + vec2(t * 0.35, -t * 0.22);
        float here_n = noise(q);
        flow += vec2(noise(q + vec2(0.0, 0.35)) - here_n, here_n - noise(q + vec2(0.35, 0.0))) * kept.a * 0.42;
        flow.y += max(kept.b - 0.55, 0.0) * 0.012 * kept.a;
        flow += 0.24 * vec2(e.x + w.x - 2.0 * flow.x + (se.y + nw.y - ne.y - sw.y) * 0.25, s.y + u.y - 2.0 * flow.y + (se.x + nw.x - ne.x - sw.x) * 0.25);
    }
    if (heat > 0.0) {
        flow.y -= heat * kept.b * smoothstep(0.45, 0.8, noise(vec2(at.x * 0.03 + 5.0, game_time * (1.0 - calm) * 0.12))) * n;
    }
    flow *= pow(0.978, n);
    vec2 body = max(player_body.zw * 0.5 - 1.0, vec2(4.0));
    flow = dragged(flow, at, m0, g0.x, body);
    flow = dragged(flow, at, m1, g0.y, vec2(0.0));
    flow = dragged(flow, at, m2, g0.z, vec2(0.0));
    flow = dragged(flow, at, m3, g0.w, vec2(0.0));
    flow = dragged(flow, at, m4, g1.x, vec2(0.0));
    flow = dragged(flow, at, m5, g1.y, vec2(0.0));
    flow = dragged(flow, at, m6, g1.z, vec2(0.0));
    flow = dragged(flow, at, m7, g1.w, vec2(0.0));
    flow = beaten(flow, at, w0, s0.x);
    flow = beaten(flow, at, w1, s0.y);
    flow = beaten(flow, at, w2, s0.z);
    flow = beaten(flow, at, w3, s0.w);
    flow = beaten(flow, at, w4, s1.x);
    flow = beaten(flow, at, w5, s1.y);
    flow = burst(burst(burst(flow, at, b0), at, b1), at, b2);
    if (solid_tile_at(at)) {
        flow = vec2(0.0);
    }
    flow = clamp(flow, vec2(-9.0), vec2(9.0));

    float base = laid(at);
    vec2 thick_was = outside ? vec2(base, 0.0) : kept.zw;
    float fast = length(flow);
    // None of it is lost by being moved: where the air parts it opens, and where it closes in it heaps up in a rim.
    float thick = thick_was.x * clamp(1.0 - heaps * 0.5, 0.88, 1.10);
    thick += (base - thick) * (1.0 - pow(1.0 - gathers * (thick > base ? 2.2 : 1.0), n));
    float stirred = max(thick_was.y * pow(0.985, n), min(fast * 0.4, 1.0));
    COLOR = vec4(flow, clamp(mix(thick, min(thick, base), buried(at)), 0.0, 1.9), stirred);
}
