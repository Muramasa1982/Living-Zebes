// The storm sky: what lies far behind the room is lifted out of half the world's dark, and out of all of it as lightning flashes.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D beneath : hint_screen_texture, filter_nearest;
uniform vec4 light_shining = vec4(1.0);
uniform float far_lit = 0.5;

void fragment() {
    vec3 seen = texture(beneath, (floor(SCREEN_UV / SCREEN_PIXEL_SIZE) + 0.5) * SCREEN_PIXEL_SIZE).rgb;
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    if (!(max(seen.r, max(seen.g, seen.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(seen * (1.0 + (light_shining.r - 1.0) * far_lit), 1.0);
}
