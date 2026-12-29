// The near air, over all the room: thin mist that slides faster than the room does, and slanting light through dust. Both are
// added on, faint enough that nothing of play is hidden by them.
shader_type canvas_item;
render_mode blend_add;

#include "look:time"

float granello(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

uniform sampler2D pass_aria : filter_linear, repeat_disable;
uniform vec4 pass_aria_area;
uniform vec2 room_size;
// How strong all of it is.
uniform float strength = 1.0;
uniform vec3 colour = vec3(0.5, 0.6, 0.7);
uniform vec3 beam = vec3(0.8, 0.9, 1.0);
uniform float density = 0.0;
uniform float shafts = 0.0;
uniform float calm = 0.0;

varying vec2 at;

void vertex() {
    at = VERTEX;
}

void fragment() {
    // Past the edges of a room smaller than the display there is no air.
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        discard;
    }
    float t = game_time * (1.0 - calm);
    vec2 air = texture(pass_aria, (at - pass_aria_area.xy) / max(pass_aria_area.zw, vec2(1.0))).gb;
    float grain = (granello(floor(at * 3.0) + fract(t)) - 0.5) * 0.004 * step(0.001, density + shafts);
    COLOR = vec4((colour * air.x * density + beam * air.y * shafts) * strength + grain, 1.0);
}
