// The liquid under its moving face. What lies below the face is the game's own water, lava and acid, by the parts the game offers mods;
// here the face itself is drawn: where it stands, the light on its slopes, its froth, and the lightning that shines through it.
shader_type canvas_item;
render_mode unshaded;
#include "look:water_body"
// The game calls its lava and acid thick_at and thin_at since 2.3.0, and lava_at and acid_at before: read under the newer names, so one
// file serves every version.
#define lava_at thick_at
#define acid_at thin_at
#include "look:hot_liquid"

uniform float specie = 0.0;
uniform float light_left = 1.0;
uniform vec2 room_size;
uniform sampler2D pass_onda : filter_nearest, repeat_disable;
// How high the open sea swells of itself, over what still water does.
uniform float mare = 0.0;
// The lightning in the water: where it struck, across and down, and how bright it still is.
uniform vec3 folgore = vec3(0.0);

varying vec2 posto;
varying vec2 tela;

void vertex() {
	posto = VERTEX;
	tela = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 cella(int c) {
	return texelFetch(pass_onda, ivec2(clamp(c, 0, int(room_size.x) / 2 - 1), 0), 0).rgb;
}

// The face at x, run smoothly from cell to cell and rounded off over its neighbours.
vec3 faccia(float x) {
	if (steady > 0.5) {
		return vec3(0.0);
	}
	float at = (x - 1.0) * 0.5;
	int c = int(floor(at));
	float f = at - float(c);
	vec3 m = cella(c - 1) * (1.0 - f) + cella(c) * (2.0 - f) + cella(c + 1) * (1.0 + f) + cella(c + 2) * f;
	return m * 0.25;
}

// What the liquid does of itself: a slow heave, and out at sea long rollers with a steeper front.
float respiro(float x, float t) {
	float quieta = sin(x * 0.051 + t * 1.15) * 0.75 + sin(x * 0.123 - t * 1.7) * 0.4;
	float a = x * 0.043 - t * 1.05;
	float b = x * 0.0205 - t * 0.62;
	float grossa = sin(a + 0.35 * sin(a)) * 1.7 + sin(b + 0.3 * sin(b)) * 1.6 + sin(x * 0.17 - t * 2.6) * 0.45;
	return mix(quieta, grossa, mare);
}

// How much rock there is about a point, run smoothly over a tile: the flash dies along a bank, it does not stop in squares.
float roccia(vec2 a) {
	vec2 g = a / 16.0 - 0.5;
	vec2 q = floor(g) * 16.0 + 8.0;
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(g));
	float su = mix(solid_tile_at(q) ? 1.0 : 0.0, solid_tile_at(q + vec2(16.0, 0.0)) ? 1.0 : 0.0, f.x);
	float giu = mix(solid_tile_at(q + vec2(0.0, 16.0)) ? 1.0 : 0.0, solid_tile_at(q + vec2(16.0, 16.0)) ? 1.0 : 0.0, f.x);
	return mix(su, giu, f.y);
}

void fragment() {
	vec2 per = vec2(dFdx(SCREEN_UV.x) / dFdx(tela.x), dFdy(SCREEN_UV.y) / dFdy(tela.y));
	vec2 px = floor(posto) + 0.5;
	vec3 onda = faccia(px.x);
	if (specie > 0.5) {
		float alzata = round(onda.r);
		vec4 fatto = specie < 1.5 ? thick_at(posto, SCREEN_UV, tela, per, alzata) : thin_at(posto, SCREEN_UV, tela, per, alzata);
		if (fatto.a <= 0.0) {
			discard;
		}
		COLOR = fatto;
	} else {
		float luce = light_left * 2.2;
		float t = water_time();
		float su = onda.r + respiro(px.x, t);
		float pende = (faccia(px.x + 3.0).r + respiro(px.x + 3.0, t) - faccia(px.x - 3.0).r - respiro(px.x - 3.0, t)) / 6.0;
		float sotto = surfaced > 0.5 ? floor(posto.y) - floor(surface + 0.5) + round(su) : 1000.0;
		if (sotto < 0.0) {
			float spruzzo = surfaced > 0.5 ? splash_at(px, -sotto - 1.0) : 0.0;
			if (spruzzo <= 0.0) {
				discard;
			}
			COLOR = vec4(water_thrown(spruzzo, luce), 1.0);
		} else {
			float vicino = exp(-sotto / 14.0);
			vec2 piega = liquid_bend(px, t, sotto) + wake_bend(px) + vec2(round(clamp(pende * 9.0, -3.0, 3.0) * vicino), 0.0);
			vec3 visto = water_body(px, sotto, piega, SCREEN_UV, tela, per, luce);
			vec3 tinta = water_tint(sotto);
			vec3 chiaro = mix(tinta, vec3(1.0), 0.6) * clamp(luce, 0.5, 1.0);
			// Over solid rock there is no water to shine: its face is only guessed there.
			float libera = solid_tile_at(px) ? 0.22 : 1.0;
			if (surfaced > 0.5) {
				// A crest is thin, and light comes through it: in whole steps, as a painter of pixels lays it.
				float cresta = clamp((su - sotto * 0.55) / 5.0, 0.0, 1.0);
				visto = mix(visto, mix(tinta, vec3(0.75, 1.0, 1.0), 0.35) * clamp(luce, 0.55, 1.0), floor(cresta * 4.0 + 0.5) * 0.25 * 0.42 * libera);
				// The slope that faces the light is lit, the other lies in its own shade.
				visto += chiaro * floor(clamp(-pende * 2.2, 0.0, 1.0) * 3.0 + 0.5) / 3.0 * 0.13 * vicino;
				visto *= 1.0 - floor(clamp(pende * 2.2, 0.0, 1.0) * 3.0 + 0.5) / 3.0 * 0.14 * vicino;
				// Its edge, and the glints that run on it.
				float brilla = step(0.80, whole_noise(vec2(px.x * 0.21 - t * 1.4, t * 0.8)));
				float orlo = sotto < 1.0 ? 0.30 + 0.45 * brilla + clamp(abs(pende) * 0.8, 0.0, 0.25) : 0.0;
				visto = mix(visto, chiaro, orlo * libera);
				// Froth, where it was churned, and on the rollers' tops.
				float bianca = onda.b + mare * clamp((su - 2.2) * 0.22, 0.0, 0.4);
				float punti = whole_hash(vec2(px.x, floor(t * 7.0) + sotto * 17.0));
				if (sotto < 3.0 && libera > 0.5 && punti < bianca * (0.95 - sotto * 0.3)) {
					visto = mix(visto, vec3(0.93, 0.98, 1.0) * clamp(luce, 0.6, 1.0), 0.8);
				}
			}
			visto = water_stirred(visto, px, sotto, luce);
			if (folgore.z > 0.0) {
				// The water itself lights up about the strike, in bands of whole pixels.
				float d = length((px - folgore.xy) * vec2(0.62, 1.0));
				float acceso = folgore.z * exp(-d / 46.0);
				float retino = whole_hash(px) * 0.08;
				visto += vec3(0.36, 0.64, 1.0) * floor((acceso * mix(1.0, 0.12, roccia(px)) + retino) * 9.0) / 9.0 * 0.46;
			}
			COLOR = vec4(visto, 1.0);
		}
	}
}
