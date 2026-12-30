// Floors that shine: the first pixels of the ground under open air show what stands over them, upside down and fading, the more where the
// ground's own picture is bright.
shader_type canvas_item;
render_mode unshaded;
#include "look:solid"

uniform sampler2D beneath : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 room_size;
uniform float riflessi = 0.0;
// How much the area's ground shines, and how much what it shows wavers, as on what is wet.
uniform float shining = 0.0;
uniform float wet = 0.0;
#include "look:time"

varying vec2 at;

void vertex() {
    at = VERTEX;
}

void fragment() {
    vec2 p = floor(at) + 0.5;
    if (any(lessThan(p, vec2(0.0))) || any(greaterThanEqual(p, room_size)) || !solid_tile_at(p)) {
        discard;
    }
    float top = floor(p.y / look_tile_size) * look_tile_size;
    // The ground's face, up to two tiles over here.
    if (solid_tile_at(vec2(p.x, top - 1.0))) {
        top -= look_tile_size;
        if (solid_tile_at(vec2(p.x, top - 1.0))) {
            discard;
        }
    }
    // A slope counts as its whole tile, and what is open of it would shine as air: none where the ground goes up or down by one tile.
    for (float side = -1.0; side < 2.0; side += 2.0) {
        float x = p.x + side * look_tile_size;
        if (solid_tile_at(vec2(x, top - 1.0)) ? !solid_tile_at(vec2(x, top - 1.0 - look_tile_size)) : (!solid_tile_at(vec2(x, top + 1.0)) && solid_tile_at(vec2(x, top + 1.0 + look_tile_size)))) {
            discard;
        }
    }
    float down = p.y - top;
    float much = shining * pow(max(1.0 - down / 30.0, 0.0), 1.3);
    if (much < 0.01 || top < 1.0) {
        discard;
    }
    vec2 per = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
    vec2 over = vec2(p.x + round(sin(p.y * 0.9 + game_time * 2.2) * wet * down * 0.08), top - down * 2.0);
    if (solid_tile_at(over)) {
        discard;
    }
    vec3 own = textureLod(beneath, SCREEN_UV + (p - at) * per, 0.0).rgb;
    vec3 seen = textureLod(beneath, SCREEN_UV + (over - at) * per, 0.0).rgb;
    float takes = 0.55 + 0.9 * max(own.r, max(own.g, own.b));
    vec3 c = textureLod(beneath, SCREEN_UV, 0.0).rgb + seen * (1.0 - own) * much * takes;
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    if (!(max(c.r, max(c.g, c.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(c, 1.0);
}
