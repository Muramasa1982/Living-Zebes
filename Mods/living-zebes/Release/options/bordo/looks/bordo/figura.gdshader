// A picture on the screen: whole, or only its shape where nothing is known.
shader_type canvas_item;
render_mode unshaded;

instance uniform vec4 shown;

// Where it is drawn larger from, and how many times; 0 for as it is.
instance uniform vec3 lens;

void vertex() {
    if (lens.z > 0.0) {
        VERTEX = lens.xy + (VERTEX - lens.xy) * lens.z;
    }
}

void fragment() {
    vec4 is = texture(TEXTURE, UV);
    if (is.a < 0.5) {
        discard;
    }
    vec3 c = shown.y > 0.5 ? vec3(0.03, 0.16, 0.13) : is.rgb;
    COLOR = vec4(c, shown.x);
}
