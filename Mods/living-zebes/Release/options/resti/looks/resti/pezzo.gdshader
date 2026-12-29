// A piece of a body, turned by whole pixels within the square it is kept in. Where it is hot its torn edge glows, and goes dark as it cools.
shader_type canvas_item;

// Which way it is turned, in radians, how hot its edge still is and how charred it is, each from 0 to 1.
instance uniform vec4 turned;
// How far it moved in the last update, and how much of that is shown yet: above 60 frames a second the game's own figures slide from
// one update to the next, and this goes with them (1 where nothing says otherwise, as at 60).
instance uniform vec2 scorre;
uniform float tra = 1.0;

void vertex() {
    VERTEX += scorre * (tra - 1.0);
}

void fragment() {
    ivec2 size = textureSize(TEXTURE, 0);
    vec2 middle = vec2(size) * 0.5;
    vec2 at = floor(UV * vec2(size)) + 0.5 - middle;
    float c = cos(turned.x), s = sin(turned.x);
    ivec2 from = ivec2(floor(vec2(c * at.x + s * at.y, -s * at.x + c * at.y) + middle));
    if (any(lessThan(from, ivec2(0))) || any(greaterThanEqual(from, size))) {
        discard;
    }
    vec4 is = texelFetch(TEXTURE, from, 0);
    if (is.r > 0.99 && is.g < 0.01 && is.b > 0.99) {
        discard;
    }
    // What was baked in as ember is orange, and nothing else quite is.
    if (is.r > 0.99 && is.b < 0.01) {
        float heat = turned.y;
        is.rgb = heat > 0.66 ? vec3(1.0, 0.80, 0.35) : heat > 0.33 ? vec3(0.95, 0.42, 0.10) : heat > 0.05 ? vec3(0.50, 0.14, 0.05) : vec3(0.10, 0.08, 0.08);
    }
    is.rgb *= 1.0 - 0.6 * turned.z;
    COLOR = vec4(is.rgb, 1.0);
}
