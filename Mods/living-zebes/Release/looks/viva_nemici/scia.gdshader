// A picture of hers as light: how bright each pixel is, in the tint given, added to what lies behind.
shader_type canvas_item;
render_mode unshaded, blend_add;

varying vec4 tint;

void vertex() {
    tint = COLOR;
}

void fragment() {
    vec4 own = textureLod(TEXTURE, UV, 0.0);
    float bright = max(own.r, max(own.g, own.b));
    COLOR = vec4(mix(own.rgb, tint.rgb * bright, 0.88) * tint.a, step(0.5, own.a));
}
