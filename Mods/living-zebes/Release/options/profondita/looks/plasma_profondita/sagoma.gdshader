// The shadow the room's tiles cast behind them: thrown down and to the right, soft, and darkest close under them. Whatever they are, so
// that a passage hidden behind a wall's picture stays hidden. Worked out here, a cell for some two pixels, and only read by the picture.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "look:tiles"

uniform vec4 pass_area;

void fragment() {
    // Where the tiles hide all there is about a cell, nothing need be drawn behind them (g).
    vec2 here = pass_area.xy + UV * pass_area.zw, cell = pass_area.zw / vec2(240.0, 136.0);
    float hidden = tile_picture_at(here).a;
    for (int i = 0; i < 4; i++) {
        hidden = min(hidden, tile_picture_at(here + (vec2(float(i & 1), float(i >> 1)) * 2.0 - 1.0) * cell * 0.9).a);
    }
    vec2 at = here - vec2(4.0, 7.0);
    float cast = 0.0;
    for (int i = 0; i < 16; i++) {
        float turn = float(i) * 2.39996;
        float r = sqrt((float(i) + 0.5) / 16.0);
        cast += tile_picture_at(at + vec2(cos(turn), sin(turn)) * r * 9.0).a;
    }
    COLOR = vec4(smoothstep(0.0, 0.85, cast / 16.0), hidden, 0.0, 1.0);
}
