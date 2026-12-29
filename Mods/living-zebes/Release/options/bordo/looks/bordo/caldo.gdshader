// The cabin by lamplight: steel as it is drawn in the middle, warmer toward the lamps in its lower corners, by steps.
shader_type canvas_item;
render_mode unshaded;

void fragment() {
    vec4 c = COLOR;
    vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
    float far = min(distance(at, vec2(116.0, 184.0)), distance(at, vec2(524.0, 184.0)) * 1.25);
    float warm = floor(clamp(1.0 - far / 120.0, 0.0, 1.0) * 5.0) / 5.0;
    c.rgb = c.rgb * mix(vec3(1.05, 1.0, 0.95), vec3(1.55, 1.18, 0.86), warm) + vec3(0.050, 0.024, 0.0) * warm * step(0.5, c.a);
    COLOR = c;
}
