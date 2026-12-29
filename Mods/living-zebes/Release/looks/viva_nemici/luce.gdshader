// An enemy lit from a place in the room by its own shot: brightest on the edge that faces it, a little on the pixel behind, and hardly at all elsewhere.
shader_type canvas_item;
render_mode unshaded, blend_add;

// Where the light is; how far it reaches, none for one that lies far off; and how much of it falls on her whole and not on her edges.
// All in one: x, y, reach, whole.
instance uniform vec4 lume;
// How far it moved in the last update, and how much of that is shown yet: above 60 frames a second the game's own figures slide from
// one update to the next, and this goes with them (1 where nothing says otherwise, as at 60).
instance uniform vec2 scorre;
uniform float tra = 1.0;

varying vec4 tint;
varying highp vec2 place;

void vertex() {
    tint = COLOR;
    place = VERTEX;
    VERTEX += scorre * (tra - 1.0);
}

bool hers(sampler2D picture, ivec2 pixel, ivec2 size) {
    return all(greaterThanEqual(pixel, ivec2(0))) && all(lessThan(pixel, size)) && texelFetch(picture, pixel, 0).a >= 0.5;
}

void fragment() {
    vec2 from = lume.xy;
    float reach = lume.z, whole = lume.w;
    ivec2 size = ivec2(round(1.0 / TEXTURE_PIXEL_SIZE));
    ivec2 pixel = ivec2(floor(UV * vec2(size)));
    if (!hers(TEXTURE, pixel, size)) {
        discard;
    }
    vec2 at = floor(place) + 0.5;
    vec2 way = from - at;
    float far = max(length(way), 0.01);
    vec2 ahead = way / far;
    float falls = reach > 0.0 ? pow(clamp(1.0 - far / reach, 0.0, 1.0), 1.5) : 1.0;
    float edge = !hers(TEXTURE, pixel + ivec2(round(ahead)), size) ? 1.0 : (!hers(TEXTURE, pixel + ivec2(round(ahead * 2.0)), size) ? 0.5 : 0.0);
    vec3 own = texelFetch(TEXTURE, pixel, 0).rgb;
    COLOR = vec4(tint.rgb * (0.25 + own) * (edge + whole) * falls * tint.a, 1.0);
}
