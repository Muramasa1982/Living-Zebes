// A glint that runs over the ship's green visor.
shader_type canvas_item;
render_mode unshaded, blend_add;

instance uniform float glint;

void fragment() {
    vec4 hull = texture(TEXTURE, UV);
    vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
    float far = abs(at.x + at.y * 0.8 - glint);
    if (hull.a < 0.5 || hull.g < 0.35 || hull.r > 0.12 || far > 9.0) {
        discard;
    }
    COLOR = vec4(0.75, 1.0, 0.85, far < 3.0 ? 0.75 : far < 6.0 ? 0.35 : 0.14);
}
