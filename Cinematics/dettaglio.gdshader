shader_type canvas_item;
render_mode blend_mix;
// I disegni del gioco sono fatti per essere visti alla loro misura. Qui, quando la scena si avvicina, ogni punto si divide in punti piu' piccoli
// (due, tre, quattro per lato: tanti quanti sono i livelli di zoom), e ognuno riceve la sua forma, le sue mezze tinte e la sua grana. Resta
// pixel art: cresce il numero dei punti, non si sfuma niente. Si parte sempre dal disegno che sta nella cartella del gioco: qui non ce n'e' nessuno.
// Chi disegna segna i pezzi da rifinire con un alfa oltre 8 (oltre 16 le macchine); il resto (parole, luci, polvere) passa com'e'.

uniform float scala = 3.0; // Punti dello schermo in uno dei 427 x 240 della scena.
uniform int grana = 0;     // 1 pelle, 2 pietra, 3 cervello, 4 metallo, 5 squame, 6 squame con l'occhio verde.
uniform sampler2D pieghe : repeat_enable, filter_nearest;
uniform float forte = 1.0;
uniform float ora = 0.0;   // Il tempo della scena.
uniform float vivo = 0.0;  // Quanto si muove da se': 0 e' una statua.
uniform float batte = 0.0; // Un battito, da 1 a 0.

varying flat vec4 tinta;

void vertex() {
	tinta = COLOR;
}

const vec3 PESI = vec3(0.299, 0.587, 0.114);

float luce(vec4 c) {
	return c.a < 0.5 ? -0.9 : dot(c.rgb, PESI);
}

vec4 lum(vec4 a, vec4 b, vec4 c, vec4 d) {
	return vec4(luce(a), luce(b), luce(c), luce(d));
}

bvec4 e(bvec4 a, bvec4 b) {
	return bvec4(a.x && b.x, a.y && b.y, a.z && b.z, a.w && b.w);
}

bvec4 o(bvec4 a, bvec4 b) {
	return bvec4(a.x || b.x, a.y || b.y, a.z || b.z, a.w || b.w);
}

bvec4 pari(vec4 a, vec4 b) {
	return lessThan(abs(a - b), vec4(0.058));
}

vec4 pesa(vec4 a, vec4 b, vec4 c, vec4 d, vec4 k, vec4 f, vec4 g, vec4 h) {
	return abs(a - b) + abs(a - c) + abs(d - k) + abs(d - f) + 4.0 * abs(g - h);
}

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// La squama in cui si cade: da che parte del suo centro, e quanto manca al bordo.
vec3 squama(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	vec2 v = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 q = f - g - vec2(caso(i + g), caso(i + g + 57.0)) * 0.7 - 0.15;
			float d = length(q);
			if (d < a) {
				b = a;
				a = d;
				v = q;
			} else {
				b = min(b, d);
			}
		}
	}
	return vec3(v, b - a);
}

vec4 prendi(sampler2D t, ivec2 p, ivec2 m) {
	return texelFetch(t, ivec2((p.x % m.x + m.x) % m.x, (p.y % m.y + m.y) % m.y), 0);
}

void fragment() {
	if (tinta.a < 4.0) {
		COLOR = tinta * texture(TEXTURE, UV);
	} else {
		// Oltre 16: una macchina. Gli spigoli restano dritti e niente grana, solo la luce che la fa tonda.
		// Oltre 24: il vetro, che ha le curve ma non la grana.
		bool vetro = tinta.a > 20.0;
		bool macchina = tinta.a > 12.0 && !vetro;
		vec4 colore = vec4(tinta.rgb, tinta.a - (vetro ? 24.0 : macchina ? 16.0 : 8.0));
		ivec2 m = textureSize(TEXTURE, 0);
		vec2 p = UV * vec2(m);
		float z = 1.0 / (max(length(dFdx(p)), 0.0001) * scala);
		// Il livello: quanti punti nuovi per lato in ogni punto vecchio.
		float n = clamp(ceil(z - 0.2), 1.0, 8.0);
		// --- La vita: da vicino la carne non sta ferma. Onde lente la attraversano, piu' piccole di un punto vecchio: si vedono solo perche'
		// qui i punti sono piu' fitti, e crescono con il livello.
		float mossa = (macchina || vetro) ? 0.0 : vivo * clamp((n - 1.0) / 2.5, 0.0, 1.2);
		// Si muove a pose, come un disegno animato a mano: poche da lontano, sempre piu' fitte avvicinandosi.
		float pose = 6.0 + 6.0 * n;
		float adesso = floor(ora * pose) / pose;
		if (mossa > 0.0) {
			vec2 centro = vec2(m) * 0.5;
			p.x += mossa * (0.34 * sin(p.y * 0.21 - adesso * 2.1) + 0.16 * sin(p.y * 0.53 + p.x * 0.17 + adesso * 3.4));
			p.y += mossa * (0.30 * sin(p.x * 0.19 + adesso * 1.7) + 0.14 * sin(p.x * 0.47 - p.y * 0.23 - adesso * 2.9));
			p -= (p - centro) * 0.022 * batte * mossa;
		}
		vec2 fine = (floor(p * n) + 0.5) / n;
		ivec2 c = ivec2(floor(fine));
		vec2 q = fract(fine);
		// --- La forma: le scalette diventano curve e diagonali pulite (il metodo xBR di Hyllian, senza sfumare).
		vec4 K = prendi(TEXTURE, c, m);
		vec4 r = K;
		if (n > 1.0 && !macchina) { // Le macchine e le distanze normali non pagano questo conto.
			vec4 A1 = prendi(TEXTURE, c + ivec2(-1, -2), m), B1 = prendi(TEXTURE, c + ivec2(0, -2), m), C1 = prendi(TEXTURE, c + ivec2(1, -2), m);
			vec4 A0 = prendi(TEXTURE, c + ivec2(-2, -1), m), A = prendi(TEXTURE, c + ivec2(-1, -1), m), B = prendi(TEXTURE, c + ivec2(0, -1), m), C = prendi(TEXTURE, c + ivec2(1, -1), m), C4 = prendi(TEXTURE, c + ivec2(2, -1), m);
			vec4 D0 = prendi(TEXTURE, c + ivec2(-2, 0), m), D = prendi(TEXTURE, c + ivec2(-1, 0), m), F = prendi(TEXTURE, c + ivec2(1, 0), m), F4 = prendi(TEXTURE, c + ivec2(2, 0), m);
			vec4 G0 = prendi(TEXTURE, c + ivec2(-2, 1), m), G = prendi(TEXTURE, c + ivec2(-1, 1), m), H = prendi(TEXTURE, c + ivec2(0, 1), m), I = prendi(TEXTURE, c + ivec2(1, 1), m), I4 = prendi(TEXTURE, c + ivec2(2, 1), m);
			vec4 G5 = prendi(TEXTURE, c + ivec2(-1, 2), m), H5 = prendi(TEXTURE, c + ivec2(0, 2), m), I5 = prendi(TEXTURE, c + ivec2(1, 2), m);
			vec4 b = lum(B, D, H, F), cc = lum(C, A, G, I), ee = vec4(luce(K));
			vec4 d = b.yzwx, f = b.wxyz, g = cc.zwxy, h = b.zwxy, i = cc.wxyz;
			vec4 i4 = lum(I4, C1, A0, G5), i5 = lum(I5, C4, A1, G0), h5 = lum(H5, F4, B1, D0), f4 = h5.yzwx;
			bvec4 taglio = greaterThan(vec4(1, -1, -1, 1) * q.y + vec4(1, 1, -1, -1) * q.x, vec4(1.5, 0.5, -0.5, 0.5));
			bvec4 basso = greaterThan(vec4(1, -1, -1, 1) * q.y + vec4(0.5, 2, -0.5, -2) * q.x, vec4(1, 1, -0.5, 0));
			bvec4 alto = greaterThan(vec4(1, -1, -1, 1) * q.y + vec4(2, 0.5, -2, -0.5) * q.x, vec4(2, 0, -1, 0.5));
			bvec4 diverso = e(notEqual(ee, f), notEqual(ee, h));
			bvec4 angolo = o(o(o(e(not(pari(f, b)), not(pari(f, cc))), e(not(pari(h, d)), not(pari(h, g)))),
					e(pari(ee, i), o(e(not(pari(f, f4)), not(pari(f, i4))), e(not(pari(h, h5)), not(pari(h, i5)))))), o(pari(ee, g), pari(ee, cc)));
			bvec4 orlo = e(lessThan(pesa(ee, cc, g, i, h5, f4, h, f), pesa(h, d, i5, f, i4, b, ee, i)), e(diverso, angolo));
			bvec4 lato_b = e(lessThanEqual(2.0 * abs(f - g), abs(h - cc)), e(e(notEqual(ee, g), notEqual(d, g)), orlo));
			bvec4 lato_a = e(greaterThanEqual(abs(f - g), 2.0 * abs(h - cc)), e(e(notEqual(ee, cc), notEqual(b, cc)), orlo));
			bvec4 nuovo = e(orlo, o(taglio, o(e(lato_b, basso), e(lato_a, alto))));
			bvec4 vicino = lessThanEqual(abs(ee - f), abs(ee - h));
			if (n > 1.0 && !macchina) {
				r = nuovo.x ? (vicino.x ? F : H) : nuovo.y ? (vicino.y ? B : F) : nuovo.z ? (vicino.z ? D : B) : nuovo.w ? (vicino.w ? H : D) : K;
			}
		}
		if (r.a > 0.5 && n > 1.0) {
			// --- Le mezze tinte: chi e' vicino e di colore simile si fonde in piu' gradini, e se ne ricava come gira la superficie.
			float l0 = luce(r);
			vec3 somma = r.rgb * 0.15;
			float peso = 0.15;
			vec2 off = q - 0.5;
			for (int y = -2; y <= 2; y++) {
				for (int x = -2; x <= 2; x++) {
					if (x * x + y * y > (macchina ? 2 : 5)) {
						continue; // Troppo lontano: non cambia niente.
					}
					vec2 k = vec2(float(x), float(y));
					vec4 s = prendi(TEXTURE, c + ivec2(x, y), m);
					if (s.a < 0.5) {
						continue;
					}
					vec2 v = k - off;
					float w = exp(-dot(v, v) * 1.25);
					float simile = exp(-dot(s.rgb - r.rgb, s.rgb - r.rgb) * (macchina || vetro ? 9.0 : 26.0));
					somma += s.rgb * w * simile;
					peso += w * simile;
				}
			}
			// Un grafico non sfuma: sceglie una tinta in mezzo, o due. La mescola va a gradini, e gli spigoli fra le tinte restano netti.
			vec3 verso = somma / peso - r.rgb;
			float passi = max(ceil(length(verso) / 0.045 - 0.5), 0.0);
			vec3 t = r.rgb + (length(verso) > 0.0001 ? normalize(verso) * min(passi * 0.045, length(verso) + 0.02) : vec3(0.0));
			// Il segno: -1 ombra, 0 niente, 1 luce. Luce dall'alto a sinistra, come nel gioco.
			float segno = 0.0;
			float scorre = adesso * step(0.01, mossa);
			float medio = smoothstep(0.05, 0.16, l0);
			vec2 su = fine;
			if (macchina || vetro) {
				segno = 0.0;
			} else if (grana == 3 && r.r > 2.0 * r.g && r.b < 0.35 * r.r + 0.02) {
				// Le pieghe del cervello, ridisegnate: cordoni tondi, solco scuro, un filo di luce bagnata che scorre.
				vec3 pg = texture(pieghe, su * 3.3 / 128.0).rgb;
				float l = dot(pg.gb - 0.5, vec2(-0.72, -0.78)) * 2.4;
				float zona = (somma / peso).r * 0.9 + (somma / peso).g * 1.3;
				// Poche masse che si leggono subito: il cervello e' una cupola con la luce in alto a sinistra, e il chiaro sta solo li'.
				float cupola = 1.0 - length((p / vec2(m) - vec2(0.42, 0.24)) * vec2(1.5, 1.7));
				float tono = pg.r * 2.5 + l * 1.5 + zona * 2.6 + cupola * 1.5 - 1.55 + batte * 0.45;
				tono = min(tono, pg.r > 0.5 && l > 0.16 && cupola > 0.42 ? 5.9 : 4.4);
				int q6 = int(clamp(floor(tono), 0.0, 5.0));
				t = q6 == 0 ? vec3(0.13, 0.0, 0.02) : q6 == 1 ? vec3(0.27, 0.01, 0.02) : q6 == 2 ? vec3(0.42, 0.04, 0.01) : q6 == 3 ? vec3(0.58, 0.10, 0.01) : q6 == 4 ? vec3(0.80, 0.27, 0.02) : vec3(0.98, 0.58, 0.20);
			} else if (grana == 6 && r.g > 1.25 * r.r) {
				segno = 0.0; // L'occhio di Botwoon non ha squame.
			} else if (grana >= 5) {
				// Squame: ognuna ha la sua luce in alto a sinistra e la sua ombra in basso a destra.
				vec3 sq = squama(su * vec2(0.36, 0.44));
				float orlo_s = smoothstep(0.30, 0.10, sq.z);
				float l = dot(normalize(sq.xy + 0.0001), vec2(-0.68, -0.73));
				segno = orlo_s > 0.5 ? (l > 0.45 ? 1.0 : l < 0.1 ? -1.0 : 0.0) : 0.0;
				segno = sq.z < 0.03 ? -1.0 : segno;
			} else if (grana == 1) {
				vec3 pg = texture(pieghe, su * vec2(1.5, 1.9) / 128.0).rgb;
				float l = dot(pg.gb - 0.5, vec2(-0.72, -0.78));
				segno = pg.r < 0.17 ? -1.0 : (pg.r < 0.42 && l < -0.10 ? 1.0 : 0.0);
			} else if (grana == 2) {
				vec3 pg = texture(pieghe, su * vec2(0.9, 0.7) / 128.0 + 0.31).rgb;
				float buco = caso(floor(su * 1.0));
				segno = pg.r < 0.07 ? -1.0 : (buco > 0.965 ? -1.0 : buco < 0.03 ? 1.0 : 0.0);
			} else if (grana == 4) {
				float riga = sin(su.x * 0.09 + su.y * 0.05 - scorre * 1.6);
				segno = riga > 0.985 ? 1.0 : 0.0;
			}
			// Accennata, non dappertutto: dove serve l'occhio la completa da solo.
			segno *= medio * step(grana == 2 || grana == 4 ? 1.5 : 3.5, n) * forte * step(0.52, texture(pieghe, su * 0.55 / 128.0 + 0.17).r);
			// L'ombra va verso il freddo, la luce verso il caldo.
			if (segno < -0.5) {
				t *= vec3(0.74, 0.73, 0.82);
			} else if (segno > 0.5) {
				t = min(t * vec3(1.20, 1.18, 1.08) + 0.018, vec3(1.0));
			}
			t = floor(clamp(t, 0.0, 1.0) * 31.0 + 0.5) / 31.0;
			r = vec4(t, 1.0);
		}
		COLOR = r * colore;
	}
}
