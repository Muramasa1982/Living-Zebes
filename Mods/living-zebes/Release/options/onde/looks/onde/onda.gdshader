// The face of the liquid, a cell for every two pixels across the room: red how far it stands over its rest, in pixels, green how fast it
// rises, in pixels an update, blue how much froth lies there. A stretched skin with a weight: each cell is drawn toward its neighbours,
// back to its rest, and loses a share of its moving. Rock where the face lies throws a wave back.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "look:solid"

uniform sampler2D last : filter_nearest, repeat_disable;
uniform int pass_round;
uniform vec2 room_size;
uniform float riposo = 0.0;
uniform float ferma = 0.0;
// How readily it hands a wave on, the share of its moving it loses, how thick it is, how hard it is drawn level.
uniform float corsa = 0.42;
uniform float perde = 0.014;
uniform float denso = 0.05;
uniform float torna = 0.0016;
// What pushes it this frame: across, how far it reaches to each side, how hard down, how hard along.
uniform float urti = 0.0;
uniform vec4 u0; uniform vec4 u1; uniform vec4 u2; uniform vec4 u3; uniform vec4 u4; uniform vec4 u5; uniform vec4 u6; uniform vec4 u7;
uniform vec4 u8; uniform vec4 u9; uniform vec4 u10; uniform vec4 u11; uniform vec4 u12; uniform vec4 u13; uniform vec4 u14; uniform vec4 u15;

const float ALTA = 6.0;

vec4 urto(int n) {
	switch (n) {
		case 0: return u0;
		case 1: return u1;
		case 2: return u2;
		case 3: return u3;
		case 4: return u4;
		case 5: return u5;
		case 6: return u6;
		case 7: return u7;
		case 8: return u8;
		case 9: return u9;
		case 10: return u10;
		case 11: return u11;
		case 12: return u12;
		case 13: return u13;
		case 14: return u14;
		default: return u15;
	}
}

bool roccia(int c) {
	float x = float(c) * 2.0 + 1.0;
	return x < 0.0 || x >= room_size.x || solid_tile_at(vec2(x, riposo + 1.0));
}

void fragment() {
	int c = int(FRAGCOORD.x);
	vec4 io = texelFetch(last, ivec2(c, 0), 0);
	if (roccia(c)) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else if (ferma > 0.5) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 a = roccia(c - 1) ? io : texelFetch(last, ivec2(c - 1, 0), 0);
		vec4 b = roccia(c + 1) ? io : texelFetch(last, ivec2(c + 1, 0), 0);
		float v = io.g + corsa * (a.r + b.r - 2.0 * io.r) - torna * io.r + denso * (a.g + b.g - 2.0 * io.g);
		v *= 1.0 - perde;
		float x = float(c) * 2.0 + 1.0;
		if (pass_round == 0) {
			int quanti = int(urti + 0.5);
			for (int n = 0; n < 16; n++) {
				if (n >= quanti) {
					break;
				}
				vec4 u = urto(n);
				float d = (x - u.x) / max(u.y, 2.0);
				float s = abs(d);
				// Pressed down under it, thrown up on both sides of it.
				float giu = s < 1.0 ? -(1.0 - s * s) : s < 2.6 ? 0.42 * sin(3.14159 * (s - 1.0) / 1.6) : 0.0;
				// Heaped up ahead of what goes along, hollowed behind it.
				float via = d * exp(-d * d * 0.7) * 1.4;
				v += u.z * giu + u.w * via;
			}
		}
		float h = io.r + v;
		h = ALTA * tanh(h / ALTA);
		float schiuma = max(io.b * 0.965 + 0.10 * (a.b + b.b - 2.0 * io.b) - 0.002, 0.0) + max(abs(v) - 0.42, 0.0) * 0.22;
		COLOR = vec4(h, h - io.r, min(schiuma, 1.0), 1.0);
	}
}
