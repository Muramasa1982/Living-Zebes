// Mist between the picture behind the room and the room's tiles: two banks at two distances, each sliding more slowly than the
// room as the view moves, so that what lies behind looks further off. The room's darkness falls on it.
shader_type canvas_item;

float granello(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

uniform sampler2D pass_aria : filter_linear, repeat_disable;
uniform vec4 pass_aria_area;
uniform vec4 view;
uniform vec2 room_size;
// How strong all of it is.
uniform float strength = 1.0;
uniform vec3 colour = vec3(0.5, 0.6, 0.7);
uniform float density = 0.0;
// How much of it gathers low in the view.
uniform float low = 0.5;

varying vec2 at;

void vertex() {
    at = VERTEX;
}

void fragment() {
    // Past the edges of a room smaller than the display there is no air.
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        discard;
    }
    float mist = texture(pass_aria, (at - pass_aria_area.xy) / max(pass_aria_area.zw, vec2(1.0))).r;
    float down = clamp((at.y - view.y) / max(view.w, 1.0), 0.0, 1.0);
    float much = density * mist * mix(1.0, 0.25 + 1.25 * down, low);
    // Hardly to be seen, and enough to keep a slow fade from showing its steps.
    much += (granello(floor(at * 3.0)) - 0.5) * 0.008 * step(0.001, density);
    COLOR = vec4(colour * (0.8 + 0.4 * mist), clamp(much * strength, 0.0, 0.75));
}
