// The screen itself: a dark green glass with rows of a tube and a faint grid, whole pixels.
shader_type canvas_item;
render_mode unshaded;
#include "look:time"

instance uniform vec4 pane;

void fragment() {
    vec2 at = floor(UV * pane.xy);
    float rows = mod(at.y, 2.0) < 1.0 ? 1.0 : 0.82;
    float grid = (mod(at.x, 16.0) < 1.0 || mod(at.y, 16.0) < 1.0) ? 0.022 : 0.0;
    float beam = mod(at.y - floor(game_time * 26.0), pane.y + 60.0);
    float swept = beam < 14.0 ? 0.016 : 0.0;
    COLOR = vec4((vec3(0.008, 0.045, 0.040) + vec3(0.25, 1.0, 0.75) * (grid + swept)) * rows, pane.z);
}
