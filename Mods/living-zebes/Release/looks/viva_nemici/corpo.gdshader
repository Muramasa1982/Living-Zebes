// An enemy's picture as it is on the display, laid again moved by whole pixels, and with its wounds torn open in it: a few crooked
// tears from a middle, each a pixel wide, that glow in it and end dark, their rims sunk in shadow. What it no longer covers shows the
// nearest pixel that is not its own.
shader_type canvas_item;
render_mode unshaded;
#include "look:beneath"

uniform float fires = 0.0;
uniform float clouds = 0.0;
uniform float feels = 0.0;
uniform float fails = 0.0;
uniform float weighs = 0.0;
// How far it is moved across; how many pixels its weight presses it down, its feet staying where they are; the number its tears are
// crooked by; and how far its head leans, its feet staying too.
instance uniform vec4 moved;
// The colour its wounds glow in, and how brightly now.
instance uniform vec4 wound;
// Its wounds: where the middle of each lies on the picture, how long its tears are, and how far they have opened, from 0 to 1.
instance uniform vec4 tear_1;
instance uniform vec4 tear_2;
instance uniform vec4 tear_3;
instance uniform vec4 tear_4;
// How far it moved in the last update, and how much of that is shown yet: above 60 frames a second the game's own figures slide from
// one update to the next, and this goes with them (1 where nothing says otherwise, as at 60).
instance uniform vec2 scorre;
uniform float tra = 1.0;

void vertex() {
    VERTEX += scorre * (tra - 1.0);
}

const float NOT_ON_IT = 2.0;

bool its(sampler2D picture, ivec2 pixel, ivec2 size) {
    return all(greaterThanEqual(pixel, ivec2(0))) && all(lessThan(pixel, size)) && texelFetch(picture, pixel, 0).a >= 0.5;
}

float dice(vec2 at) {
    vec3 p = fract(vec3(at.xyx) * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

// How far aside a tear has bent, so far along it.
float bends(float along, float seed, float wide) {
    float k = along / 3.0, i = floor(k);
    float a = i > 0.0 ? (dice(vec2(i, seed)) - 0.5) * wide : 0.0, b = (dice(vec2(i + 1.0, seed)) - 0.5) * wide;
    return mix(a, b, k - i);
}

// How far along one tear a pixel lies, from 0 to 1.
float tear(vec2 off, float angle, float reach, float seed, float wide) {
    vec2 way = vec2(cos(angle), sin(angle));
    float along = dot(off, way), aside = off.y * way.x - off.x * way.y;
    if (along < 0.0 || along > reach) {
        return NOT_ON_IT;
    }
    float slope = abs(bends(along + 0.5, seed, wide) - bends(along - 0.5, seed, wide));
    return abs(aside - bends(along, seed, wide)) <= 0.5 + slope * 0.45 ? along / reach : NOT_ON_IT;
}

// How far from a wound's middle a pixel of it lies, from 0 to 1.
float torn(vec2 off, float reach, float opened, float seed) {
    if (opened <= 0.05 || max(abs(off.x), abs(off.y)) > reach * 1.3) {
        return NOT_ON_IT;
    }
    float wide = min(3.4, reach * 0.3);
    float best = dot(off, off) <= (reach > 9.0 ? 1.3 : 0.5) ? 0.0 : NOT_ON_IT;
    float turn = dice(vec2(seed, 3.1)) * 6.283;
    for (int i = 0; i < 3; i++) {
        float r = float(i), angle = turn + r * 2.09 + (dice(vec2(seed, r + 5.7)) - 0.5) * 1.1;
        float far = reach * (0.6 + 0.4 * dice(vec2(seed, r + 9.2))), own = seed + r * 17.3;
        best = min(best, tear(off, angle, far, own, wide));
        if (reach > 7.0) {
            // It splits once on its way.
            float from = far * 0.45, bent = bends(from, own, wide);
            vec2 split = vec2(cos(angle) * from - sin(angle) * bent, sin(angle) * from + cos(angle) * bent);
            float on = tear(off - split, angle + (dice(vec2(seed, r + 13.0)) > 0.5 ? 0.85 : -0.85), far * 0.42, own + 4.1, wide);
            if (on < NOT_ON_IT) {
                best = min(best, 0.5 + on * 0.5);
            }
        }
    }
    return best <= opened ? best : NOT_ON_IT;
}

float wounds(ivec2 pixel) {
    vec2 at = vec2(pixel);
    float seed = moved.z;
    return min(min(torn(at - tear_1.xy, tear_1.z, tear_1.w, seed), torn(at - tear_2.xy, tear_2.z, tear_2.w, seed + 31.7)), min(torn(at - tear_3.xy, tear_3.z, tear_3.w, seed + 57.1), torn(at - tear_4.xy, tear_4.z, tear_4.w, seed + 83.9)));
}

void fragment() {
    ivec2 size = ivec2(round(1.0 / TEXTURE_PIXEL_SIZE));
    ivec2 pixel = ivec2(floor(UV * vec2(size)));
    float foot = float(size.y), over = foot - (float(pixel.y) + 0.5);
    float tall = max(foot - moved.y, foot * 0.6);
    ivec2 from = ivec2(pixel.x - int(round(moved.x)) - int(round(moved.w * clamp(over / tall, 0.0, 1.0))), int(floor(foot - over * foot / tall)));
    ivec2 seen = from;
    bool body = its(TEXTURE, from, size);
    float deep = NOT_ON_IT;
    bool rim = false;
    // Never on its outline.
    if (wound.a > 0.0 && body && its(TEXTURE, from + ivec2(1, 0), size) && its(TEXTURE, from - ivec2(1, 0), size) && its(TEXTURE, from + ivec2(0, 1), size) && its(TEXTURE, from - ivec2(0, 1), size)) {
        deep = wounds(from);
        rim = deep == NOT_ON_IT && min(min(wounds(from + ivec2(1, 0)), wounds(from - ivec2(1, 0))), min(wounds(from + ivec2(0, 1)), wounds(from - ivec2(0, 1)))) < NOT_ON_IT;
    }
    if (from == pixel && deep == NOT_ON_IT && !rim) {
        discard;
    }
    if (!body) {
        if (!its(TEXTURE, pixel, size)) {
            discard;
        }
        bool found = false;
        for (int far = 1; far <= 6 && !found; far++) {
            for (int turn = 0; turn < 4 && !found; turn++) {
                ivec2 to = turn == 0 ? ivec2(1, 0) : turn == 1 ? ivec2(-1, 0) : turn == 2 ? ivec2(0, -1) : ivec2(0, 1);
                if (!its(TEXTURE, pixel + to * far, size)) {
                    seen = pixel + to * far;
                    found = true;
                }
            }
        }
        if (!found) {
            discard;
        }
    }
    // One of the game's pixels is several of the display's.
    vec2 at = UV * vec2(size), one = SCREEN_PIXEL_SIZE / max(vec2(abs(dFdx(at.x)), abs(dFdy(at.y))), vec2(0.0001));
    vec3 shown = beneath_at(SCREEN_UV + (vec2(seen) + 0.5 - at) * one, SCREEN_PIXEL_SIZE).rgb;
    if (rim) {
        shown *= 0.5;
    } else if (deep < NOT_ON_IT) {
        shown = deep < 0.3 ? min(wound.rgb + 0.35 * wound.a, vec3(1.0)) : wound.rgb * (deep < 0.68 ? 1.0 : 0.55) * mix(0.75, 1.0, wound.a);
    }
    COLOR = vec4(shown, 1.0);
}
