// What lies behind the room's tiles, drawn again with depth.
shader_type canvas_item;
// What it reads was lit already.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D pass_sagoma : repeat_disable, filter_linear;
uniform vec4 pass_sagoma_area;
uniform vec4 view;
uniform vec4 player_body;
// How many pixels the brightest of it stands out by at the display's edge.
uniform float raised = 5.0;
// How far apart the points are that soften it, in pixels.
uniform float soft = 0.75;
// How strongly its slopes catch the light.
uniform float relief = 1.0;
// How dark the shadow of the room's tiles is on it.
uniform float shadow = 0.62;

varying vec2 at;

void vertex() {
    at = VERTEX;
}

vec3 seen(vec2 uv) {
    return texture(screen, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
}

float bright(vec3 c) {
    return dot(c, vec3(0.3, 0.55, 0.15));
}

// How high it stands: smoothed, so that single bright pixels do not stand out alone.
float height(vec2 uv, vec2 per) {
    vec2 d = per * vec2(1.1, 0.7);
    return smoothstep(0.02, 0.6, (bright(seen(uv + d)) + bright(seen(uv - d))) * 0.5);
}

void fragment() {
    // One of the game's pixels, as a share of the screen.
    vec2 per = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
    vec2 out_from = (at - view.xy - view.zw * 0.5) / max(view.zw * 0.5, vec2(1.0));

    // The tiles before it (sagoma): their shadow, and where they hide it whole.
    vec2 tiles = texture(pass_sagoma, (at - pass_sagoma_area.xy) / max(pass_sagoma_area.zw, vec2(1.0))).rg;
    if (tiles.g > 0.995) {
        discard;
    }

    // What stands high is nearer, and lies further out from the display's middle than what is low: found by stepping in from the
    // highest it could be. It shifts as the view moves, since where it lies on the display does.
    vec2 whole = out_from * raised * per;
    vec2 uv = SCREEN_UV - whole;
    float level = 1.0, before = 0.0;
    for (int i = 0; i < 4; i++) {
        float gap = height(uv, per) - level;
        if (gap >= 0.0) {
            // Between this step and the one before it, where the two would meet.
            level += 0.25 * gap / max(gap - before, 0.001) * step(0.5, float(i));
            uv = SCREEN_UV - whole * level;
            break;
        }
        before = gap;
        level -= 0.25;
        uv = SCREEN_UV - whole * level;
    }

    // Softened a little; and how bright it is to each side of here, for its slopes.
    vec2 s = per * soft * 0.8, w = per * 1.7;
    vec3 c = seen(uv) * 0.32 + (seen(uv + s) + seen(uv - s) + seen(uv + vec2(s.x, -s.y)) + seen(uv + vec2(-s.x, s.y))) * 0.17;

    // Its slopes catch a light from above and to the left, and Samus's own as she comes near.
    float ne = smoothstep(0.02, 0.6, bright(seen(uv + vec2(w.x, -w.y)))), nw = smoothstep(0.02, 0.6, bright(seen(uv - w)));
    float se = smoothstep(0.02, 0.6, bright(seen(uv + w))), sw = smoothstep(0.02, 0.6, bright(seen(uv + vec2(-w.x, w.y))));
    vec2 slope = vec2(nw + sw - ne - se, nw + ne - sw - se) * 0.42;
    float key = dot(slope, normalize(vec2(-0.55, -0.83)));
    vec2 to_her = player_body.xy + player_body.zw * 0.5 - at;
    float near_her = exp(-dot(to_her, to_her) / 7000.0);
    float hers = dot(slope, to_her / (length(to_her) + 12.0));
    c *= 1.0 + relief * (clamp(key, -0.6, 0.8) * 0.9 + near_her * clamp(hers, -0.4, 0.9) * 1.1);
    c *= 1.0 + near_her * 0.16 * relief;

    c *= 1.0 - shadow * tiles.r;

    // Further off is a little darker, so that the room stands out before it.
    c *= 0.9;
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid.
    vec3 here = max(c, textureLod(screen, SCREEN_UV, 0.0).rgb);
    if (!(max(here.r, max(here.g, here.b)) > 0.0)) {
        discard;
    }
    COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
