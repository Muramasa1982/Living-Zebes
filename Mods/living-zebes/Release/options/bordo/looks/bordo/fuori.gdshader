// What lies beyond the glass, as bright as eyes used to the dark see it, and lit up by lightning.
shader_type canvas_item;
render_mode unshaded;

instance uniform float flash;

void fragment() {
    vec4 c = COLOR;
    if (c.a < 0.02) {
        discard;
    }
    float lit = floor(flash * 4.0 + 0.5) / 4.0;
    vec3 seen = c.rgb * vec3(1.10, 1.12, 1.25);
    seen += c.rgb * vec3(0.9, 1.0, 1.4) * lit + vec3(0.03, 0.04, 0.08) * lit;
    COLOR = vec4(min(seen, vec3(1.0)), c.a);
}
