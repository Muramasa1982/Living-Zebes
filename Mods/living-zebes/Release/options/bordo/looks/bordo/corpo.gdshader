// Samus on the stand, in the suit she wears: made whole from her feet up as the light passes, and above it only the shape to be filled.
shader_type canvas_item;
render_mode unshaded;
#include "look:time"

instance uniform vec4 worn;

const vec3 WAS[3] = { vec3(82.0, 41.0, 99.0), vec3(165.0, 66.0, 181.0), vec3(255.0, 132.0, 132.0) };
const vec3 POWER[3] = { vec3(90.0, 90.0, 0.0), vec3(173.0, 173.0, 0.0), vec3(239.0, 239.0, 0.0) };
const vec3 VARIA[3] = { vec3(115.0, 33.0, 0.0), vec3(247.0, 107.0, 0.0), vec3(255.0, 189.0, 0.0) };

bool line(vec4 c) {
    return c.a > 0.5 && min(c.r, min(c.g, c.b)) > 0.985;
}

// The picture has white lines pointing at her: what lies beside them is seen in their place.
vec4 seen(sampler2D from, vec2 uv, vec2 px) {
    vec4 c = texture(from, uv);
    if (!line(c)) {
        return c;
    }
    for (int i = 1; i < 5; i++) {
        vec4 up = texture(from, uv - vec2(0.0, px.y * float(i)));
        if (!line(up)) {
            return up;
        }
        vec4 down = texture(from, uv + vec2(0.0, px.y * float(i)));
        if (!line(down)) {
            return down;
        }
    }
    return vec4(0.0);
}

void fragment() {
    vec4 c = seen(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
    if (c.a < 0.5) {
        discard;
    }
    float row = floor(UV.y / TEXTURE_PIXEL_SIZE.y), from = row - worn.y;
    vec3 to = c.rgb;
    if (worn.x < 1.5) {
        for (int i = 0; i < 3; i++) {
            if (distance(c.rgb * 255.0, WAS[i]) < 4.0) {
                to = (worn.x > 0.5 ? VARIA[i] : POWER[i]) / 255.0;
            }
        }
    }
    float light = dot(c.rgb, vec3(0.35, 0.5, 0.15));
    if (from < 0.0) {
        // Not yet: a ghost of light, row by row.
        if (mod(row + floor(game_time * 14.0), 3.0) < 1.0) {
            discard;
        }
        COLOR = vec4(mix(vec3(0.0, 0.10, 0.12), vec3(0.25, 0.95, 0.88), floor(light * 5.0) / 4.0), 0.62);
    } else if (from < 3.0) {
        COLOR = vec4(0.85, 1.0, 0.97, 1.0);
    } else if (from < 12.0) {
        COLOR = vec4(mix(to, vec3(0.10, 0.80, 0.72), step(mod(row * 5.0 + floor(UV.x / TEXTURE_PIXEL_SIZE.x) * 3.0, 7.0), 3.0 - from * 0.25)), 1.0);
    } else {
        COLOR = vec4(to, 1.0);
    }
}
