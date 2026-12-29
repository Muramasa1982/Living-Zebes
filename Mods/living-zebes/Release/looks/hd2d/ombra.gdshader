// The shadow someone throws on what lies behind them, out of a light beside them: their own picture, larger and pushed off away from the
// light, as on a wall a little way back. It lies behind the room's rock,
// whose own drawing covers it to the pixel: cut tile by tile, squares of dark showed about every point of rock.
shader_type canvas_item;
render_mode unshaded;

uniform float ombre = 0.0;
uniform vec2 room_size = vec2(100000.0);
// Where the light is, how far it reaches and how dark its shadows are; and how much larger they are than who throws them.
instance uniform vec4 lamp;
instance uniform float larger;
// 1 for the light itself, as it lies in the air and on what is behind; nought for a shadow in it.
instance uniform float shines;

varying vec2 own;
varying vec2 cast;
varying vec4 tint;

const float LAID[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
    own = VERTEX;
    tint = COLOR;
    VERTEX = lamp.xy + (VERTEX - lamp.xy) * larger;
    cast = VERTEX;
}

void fragment() {
    vec2 at = floor(cast) + 0.5;
    // Past the room's sides there is nothing to light.
    if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, room_size))) {
        discard;
    }
    float falls = clamp(1.0 - length(at - lamp.xy) / lamp.z, 0.0, 1.0);
    if (shines > 0.5) {
        ivec2 cell = ivec2(at) % 4;
        float grain = (LAID[cell.y * 4 + cell.x] + 0.5) / 16.0 - 0.5;
        COLOR = vec4(tint.rgb, max(floor(falls * sqrt(falls) * lamp.w * 40.0 + 0.5 + grain) / 40.0, 0.0));
    } else {
    // The picture's pixel this one of the shadow's comes from.
    vec2 from = lamp.xy + (at - lamp.xy) / larger;
    vec2 per = vec2(dFdx(UV.x) / dFdx(own.x), dFdy(UV.y) / dFdy(own.y));
    vec2 uv = UV + (from - own) * per;
    float dark = 0.0;
    for (int i = 0; i < 4; i++) {
        vec2 there = uv + (vec2(float(i & 1), float(i >> 1)) - 0.5) * 1.6 * per;
        if (all(greaterThanEqual(there, vec2(0.0))) && all(lessThan(there, vec2(1.0)))) {
            dark += step(0.5, textureLod(TEXTURE, there, 0.0).a) * 0.25;
        }
    }
    COLOR = vec4(0.0, 0.0, 0.012, dark * lamp.w * smoothstep(0.0, 0.45, falls));
    }
}
