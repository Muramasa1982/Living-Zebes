// The bolt, drawn as much darker as the storm sky over it brightens it again.
shader_type canvas_item;
render_mode unshaded;
uniform vec4 light_shining = vec4(1.0);
uniform float far_lit = 0.5;

void fragment() {
    COLOR = vec4(COLOR.rgb / (1.0 + (light_shining.r - 1.0) * far_lit), COLOR.a);
}
