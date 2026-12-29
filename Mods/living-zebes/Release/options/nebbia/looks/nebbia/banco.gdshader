// A layer of the mist as it is drawn (banchi): a pixel of the game's at a time, in a few steps of thickness laid as the game's own pictures
// shade.
shader_type canvas_item;

uniform sampler2D pass_banchi : filter_linear, repeat_disable;
uniform vec4 pass_banchi_area;
uniform vec2 room_size;
uniform vec3 colour = vec3(0.5, 0.6, 0.7);
// 0 behind all that stands in the room, 1 before it.
uniform float seed = 0.0;
uniform vec4 player_body;

varying vec2 at;

void vertex() {
    at = VERTEX;
}

const float LAID[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        discard;
    }
    vec2 p = floor(at) + 0.5;
    vec4 both = texture(pass_banchi, (p - pass_banchi_area.xy) / max(pass_banchi_area.zw, vec2(1.0)));
    float all = mix(both.r, both.b, seed), shade = mix(both.g, both.a, seed);
    if (all < 0.015) {
        discard;
    }
    if (seed > 0.5) {
        // Over her it lies thick about her legs, and never so thick about her head that she cannot be made out.
        vec2 half_body = max(player_body.zw * 0.5, vec2(1.0)), off = abs(p - player_body.xy - half_body);
        float upon = 1.0 - smoothstep(0.0, 7.0, length(max(off - half_body, vec2(0.0))));
        float down = clamp((p.y - player_body.y) / (half_body.y * 2.0), 0.0, 1.0);
        all = mix(min(all, 0.58), min(all, mix(0.16, 0.62, down * down)), upon);
    }
    ivec2 cell = ivec2(p) % 4;
    float grain = (LAID[cell.y * 4 + cell.x] + 0.5) / 16.0 - 0.5;
    const float FINE = 0.04;
    all = floor(all / FINE + 0.5 + grain * 0.95) * FINE;
    if (all <= 0.0) {
        discard;
    }
    shade = floor(shade * 9.0 + 0.5 + grain * 0.8) / 9.0;
    COLOR = vec4(colour * shade, min(all, 0.60));
}
