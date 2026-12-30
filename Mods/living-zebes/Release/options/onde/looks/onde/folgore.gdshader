// Lightning: it shines of itself, added to what lies behind it, and no dark of the room's falls on it.
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 light_shining = vec4(1.0);
void fragment() {
	COLOR = vec4(COLOR.rgb * COLOR.a * clamp(light_shining.rgb, vec3(1.0), vec3(3.0)), 1.0);
}
