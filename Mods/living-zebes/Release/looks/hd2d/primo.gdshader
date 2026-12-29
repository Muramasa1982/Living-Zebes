// What passes close before the eye (vicini), laid over the room: dark, soft, and with a little of the area's light along one side.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D pass_vicini : filter_linear, repeat_disable;
uniform vec4 pass_vicini_area;
uniform vec2 room_size;
uniform float primo = 0.0;
uniform vec3 dark = vec3(0.01, 0.015, 0.02);
uniform vec3 rim = vec3(0.1, 0.15, 0.2);

varying vec2 at;

void vertex() {
    at = VERTEX;
}

void fragment() {
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        discard;
    }
    vec4 here = texture(pass_vicini, (at - pass_vicini_area.xy) / max(pass_vicini_area.zw, vec2(1.0)));
    if (here.a < 0.004) {
        discard;
    }
    COLOR = vec4(dark * (0.7 + 0.6 * here.b) + rim * here.g, here.a);
}
