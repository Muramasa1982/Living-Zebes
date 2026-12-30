// Her picture as it is on the display, laid again with the cannon driven back into her arm and her body after it, the cannon glowing
// as it is hot, and all of her dimmed as her suit fails: each of her pixels whole, from where it was. What she no longer covers shows the nearest pixel that is not hers.
shader_type canvas_item;
render_mode unshaded;
#include "look:beneath"

uniform float kicks = 0.0;
uniform float weighs = 0.0;
uniform float heats = 0.0;
uniform float ails = 0.0;
uniform float shines = 0.0;
// Whether she aims any way round, the angle, and when it was told: for fluido.gd, which reads it here.
uniform vec3 mirando = vec3(0.0);
// The cannon's end on her picture and the way it points, across and down; how far it is driven back, and how much of it slides.
instance uniform vec4 cannon;
instance uniform vec2 back;
// How far her body goes, across and down; the row of her hips, and that of her feet, which stay where they are (none in the air).
instance uniform vec4 body;
// How hot the cannon is, from 0 to 1, and how much of her light is left.
instance uniform float hot;
instance uniform float dimmed;
// How far her arm is turned from the way the picture has it, clockwise, and how far the end of her cannon goes with it; 1 for a picture
// that is of the cannon alone, all of which turns.
instance uniform vec4 turned;
// The colour of the shot she has just fired, which her suit shines in, and how much.
instance uniform vec4 shine;

// The colours metal takes as it heats, in steps, as a palette has them.
vec3 metal(float heat) {
    return heat < 0.17 ? vec3(0.23, 0.02, 0.05) : heat < 0.34 ? vec3(0.52, 0.05, 0.03) : heat < 0.5 ? vec3(0.84, 0.17, 0.03)
        : heat < 0.67 ? vec3(1.0, 0.45, 0.06) : heat < 0.84 ? vec3(1.0, 0.77, 0.26) : vec3(1.0, 0.96, 0.78);
}

bool hers(sampler2D picture, ivec2 pixel, ivec2 size) {
    return all(greaterThanEqual(pixel, ivec2(0))) && all(lessThan(pixel, size)) && texelFetch(picture, pixel, 0).a >= 0.5;
}

void fragment() {
    ivec2 size = ivec2(round(1.0 / TEXTURE_PIXEL_SIZE));
    ivec2 pixel = ivec2(floor(UV * vec2(size)));
    float whole = body.w > body.z ? clamp((body.w - float(pixel.y)) / (body.w - body.z), 0.0, 1.0) : 1.0;
    ivec2 from = pixel - ivec2(round(body.xy * whole));
    // The arm at another angle: each pixel of it whole from where the picture has it, turned about the cannon's end and moved with that.
    bool swung = turned.xyz != vec3(0.0), arm = false, alone = turned.w > 0.5;
    if (swung) {
        vec2 end = floor(cannon.xy) + 0.5, line = normalize(cannon.zw);
        vec2 to = vec2(from) + 0.5 - (end + turned.yz);
        float c = cos(-turned.x), s = sin(-turned.x);
        vec2 was = vec2(to.x * c - to.y * s, to.x * s + to.y * c);
        ivec2 there = ivec2(floor(end + was));
        float along_was = dot(was, line), beside_was = abs(was.x * line.y - was.y * line.x);
        if ((alone || along_was <= 4.0 && along_was >= -15.0 && beside_was < (cannon.z * cannon.w != 0.0 ? 6.4 : 5.2)) && hers(TEXTURE, there, size)) {
            from = there;
            arm = true;
        } else {
            // Where the arm was there is what lies behind her, but for her own body at its root.
            vec2 off_was = vec2(from) + 0.5 - end;
            float here = dot(off_was, line);
            if (alone || here <= 4.0 && here >= (cannon.z * cannon.w != 0.0 ? -11.0 : -8.0) && abs(off_was.x * line.y - off_was.y * line.x) < (cannon.z * cannon.w != 0.0 ? 6.8 : 5.4)) {
                from = ivec2(-1000);
            }
        }
    }
    vec2 points = cannon.zw, off = vec2(from) - round(cannon.xy);
    ivec2 way = ivec2(round(points));
    float long = max(length(points), 0.001), along = dot(off, points) / (long * long), beside = abs(off.x * points.y - off.y * points.x) / long;
    bool slides = back.x != 0.0 && beside < 5.3 && along <= 3.5 && along >= -back.y;
    if (slides) {
        // Where the cannon was it leaves what is behind it; where it goes, nothing of her is lost beside it.
        ivec2 slid = from + ivec2(round(points * back.x));
        if (hers(TEXTURE, slid, size) || along + back.x > -2.5) {
            from = slid;
        }
    }
    // How hot this pixel of the cannon is: the muzzle most, less and less towards her arm.
    vec2 on = vec2(from) - round(cannon.xy);
    float up = dot(on, points) / (long * long), aside = abs(on.x * points.y - on.y * points.x) / long;
    float warm = hot > 0.0 && aside < 5.3 && up <= 3.5 && up > -11.0
        && hers(TEXTURE, from, size) ? clamp(hot * 1.5 + up / 12.0 * 0.75, 0.0, 1.0) : 0.0;
    if (!swung && kicks + weighs + heats + ails + shines < 0.5 || from == pixel && warm <= 0.0 && (dimmed <= 0.0 && shine.a <= 0.0 || !hers(TEXTURE, pixel, size))) {
        discard;
    }
    ivec2 seen = from;
    if (!hers(TEXTURE, from, size)) {
        if (!hers(TEXTURE, pixel, size)) {
            discard;
        }
        // The nearest pixel past her edge, looked for first the way the cannon points, then all about.
        bool found = false;
        for (int far = 1; far <= 9 && !found; far++) {
            for (int turn = 0; turn < 9 && !found; turn++) {
                ivec2 to = turn == 0 ? way : ivec2((turn - 1) % 2 == 0 ? (turn < 5 ? 1 : -1) : 0, (turn - 1) % 2 == 1 ? (turn < 5 ? 1 : -1) : 0);
                if (!hers(TEXTURE, pixel + to * far, size)) {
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
    // Some telephones hand back an empty copy of the display: nothing true to lay again there, so nothing is laid. An outline is
    // black too, so what lies about it is asked as well.
    if (!(max(shown.r, max(shown.g, shown.b)) > 0.0)) {
        float about = 0.0;
        for (int i = 0; i < 8; i++) {
            float far = i < 4 ? 3.0 : 9.0;
            int turn = i % 4;
            vec2 to = turn == 0 ? vec2(far, 0.0) : turn == 1 ? vec2(-far, 0.0) : turn == 2 ? vec2(0.0, far) : vec2(0.0, -far);
            vec3 there = beneath_at(SCREEN_UV + to * one, SCREEN_PIXEL_SIZE).rgb;
            about = max(about, max(there.r, max(there.g, there.b)));
        }
        if (!(about > 0.0)) {
            discard;
        }
    }
    if (hers(TEXTURE, from, size)) {
        shown *= 1.0 - dimmed;
        if (shine.a > 0.0) {
            // Her own lights and darks in the shot's colour: her outline stays dark, and so does the cannon, against the flash before it.
            float own = dot(texelFetch(TEXTURE, from, 0).rgb, vec3(0.3, 0.6, 0.1));
            bool gun = way != ivec2(0) && aside < 5.3 && up <= 3.5 && up > -11.0;
            vec3 lit = min(shine.rgb * (0.28 + own * 1.15) + vec3(max(own - 0.55, 0.0) * 0.9), vec3(1.0));
            shown = gun ? shown * (1.0 - 0.35 * shine.a) : mix(shown, lit, shine.a * smoothstep(0.03, 0.2, own));
        }
        if (warm > 0.0) {
            // Her own picture's lights and darks stay. The metal of the cannon is green; its outline and rings glow last, and the
            // sleeve behind it takes only what is left of the heat.
            vec3 paint = texelFetch(TEXTURE, from, 0).rgb;
            float light = dot(paint, vec3(0.3, 0.6, 0.1));
            if (light < 0.12) {
                warm = max(warm - 0.4, 0.0) * 0.42;
            } else if (paint.g < max(paint.r, paint.b) * 1.12) {
                warm = up < -7.0 ? 0.0 : max(warm - 0.62, 0.0);
            }
            float heat = clamp(warm * 0.85 + (light - 0.32) * 0.8 * min(warm * 2.0, 1.0), 0.0, 1.0);
            shown = mix(shown, metal(heat), floor(min(warm * 1.8, 1.0) * 4.0 + 0.5) / 4.0);
        }
    }
    COLOR = vec4(shown, 1.0);
}
