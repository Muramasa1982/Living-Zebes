// A falling drop: a streak a pixel wide that lies along its own way, from a faint tail to its tip. What it is comes in its colour:
// how fast it goes across and down, how long it is, and how much of it is seen.
shader_type canvas_item;
uniform float flash = 0.0;
// Above 60 frames a second, how much of the last update's fall is shown yet (1 where nothing says otherwise).
uniform float tra = 1.0;

varying flat vec4 drop;

const float SHADE[4] = {0.25, 0.45, 0.7, 1.0};

void vertex() {
    drop = vec4((COLOR.r - 0.5) * 24.0, COLOR.g * 16.0, round(COLOR.b * 16.0), COLOR.a);
    VERTEX += drop.xy * (tra - 1.0);
}

void fragment() {
    float whole = drop.z;
    vec2 at = floor(UV * vec2(2.0 * whole + 1.0, whole));
    int run = int(clamp(floor(at.y / whole * 4.0), 0.0, 3.0));
    float slant = drop.x / drop.y * whole;
    if (at.x - whole != -roundEven(slant * (1.0 - (float(run) + 0.5) / 4.0))) {
        discard;
    }
    vec4 colour = mix(vec4(mix(vec3(0.7, 0.76, 0.92), vec3(0.8, 0.86, 1.0), step(0.6, drop.w)), drop.w), vec4(0.94, 0.96, 1.0, 0.95), flash);
    COLOR = vec4(colour.rgb, colour.a * SHADE[run]);
}
