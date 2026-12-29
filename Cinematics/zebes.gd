extends Node2D
## La morte di Zebes, in grande: si dipinge tutta qui dentro, a piccoli pixel, e finale.gd la mette al suo posto nel finale del gioco.
## Il pianeta e' il disegno vero del gioco; crepe, zolle, fuoco e luce ci nascono sopra. Unita': i pixel del gioco, 256 x 224.

const ORIGINE := Vector2(-96, -8)
const LARGA := Vector2i(448, 240)
const FINE := 2 ## quanti pixel nostri in uno del gioco
const CENTRO := Vector2(128, 112)
const DISCO := Vector2(123.5, 121.0) ## dove sta Zebes nel suo foglio
const RAGGIO_DISCO := 49.0
const ZOLLE := 96

const BASE := """shader_type canvas_item;
render_mode unshaded%MODO%;
uniform float t = 0.0;
uniform vec2 centro = vec2(128.0, 112.0);
uniform float raggio = 58.0;
uniform float male = 0.0;
uniform float crolla = 0.0;
uniform float eta = -1.0;
uniform float dentro = 0.0;
uniform float volo = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
%COMUNE%
vec2 punto() { return (floor(at * 2.0) + 0.5) * 0.5; }
// Il colore del fuoco secondo il calore: brace, arancio, oro, bianco.
vec3 fuoco(float k) {
	k = max(k, 0.0);
	vec3 c = mix(vec3(0.0), vec3(0.30, 0.035, 0.085), smoothstep(0.0, 0.22, k));
	c = mix(c, vec3(0.86, 0.17, 0.035), smoothstep(0.18, 0.46, k));
	c = mix(c, vec3(1.0, 0.56, 0.12), smoothstep(0.42, 0.70, k));
	c = mix(c, vec3(1.0, 0.88, 0.52), smoothstep(0.66, 0.95, k));
	return mix(c, vec3(1.25, 1.20, 1.10), smoothstep(0.92, 1.35, k));
}
"""

## Lo spazio, la sfera di fuoco e quel che ne resta.
const SPAZIO := """
float stelle(vec2 p, float cella, float quante, float seme) {
	vec2 i = floor(p / cella), f = p - i * cella;
	float r = caso(i + seme);
	vec2 dove = floor(vec2(caso(i + seme + 3.7), caso(i + seme + 9.2)) * (cella - 2.0)) + 1.0, d = abs(floor(f * 2.0) * 0.5 - dove);
	float luccica = 0.60 + 0.40 * sin(t * (0.8 + r * 2.4) + r * 40.0);
	return (step(d.x + d.y, 0.1) + step(d.x + d.y, 0.6) * step(0.80, r) * 0.35 * luccica) * step(1.0 - quante, r) * luccica;
}
void fragment() {
	vec2 p = punto(), d = p - centro;
	float r = length(d);
	vec2 v = d / max(r, 0.001);
	// L'onda d'urto piega la luce delle stelle mentre passa.
	float corre = eta > 0.0 ? 430.0 * (1.0 - exp(-eta * 0.55)) : 0.0;
	float piega = eta > 0.0 ? exp(-pow((r - corre) / (7.0 + eta * 5.0), 2.0)) * exp(-eta * 0.35) : 0.0;
	vec2 q = p - v * piega * 13.0 + v * crolla * 26.0 * exp(-r / 70.0) * step(eta, 0.0);
	float n = nube(q * 0.011 + vec2(0.0, t * 0.0025)), m = nube(q * 0.021 + n * 1.7 + 7.0);
	float b = (q.y - 112.0) * 0.86 - (q.x - 128.0) * 0.42 + 18.0, banda = exp(-b * b / 5200.0);
	vec3 c = mix(vec3(0.085, 0.030, 0.155), vec3(0.300, 0.085, 0.130), smoothstep(0.30, 0.75, m)) * smoothstep(0.30, 0.80, n) * (0.30 + 1.15 * banda);
	c += vec3(0.050, 0.075, 0.160) * smoothstep(0.55, 0.85, nube(q * 0.016 + 31.0)) * (1.0 - banda * 0.6);
	c *= 0.35 + 0.65 * smoothstep(0.35, 0.62, nube(q * 0.03 - n * 2.0 + 60.0));
	float polvere = nube(q * 0.055 + n * 3.0);
	c *= 0.75 + 0.5 * polvere;
	c += vec3(0.62, 0.58, 0.86) * stelle(q, 13.0, 0.40, 1.0) * 0.45;
	c += vec3(0.95, 0.82, 0.74) * stelle(q + 200.0, 29.0, 0.42, 5.0) * 0.75;
	c += vec3(0.82, 0.90, 1.00) * stelle(q + 400.0, 61.0, 0.45, 11.0) * 1.1;
	// Zebes morente accende la nebulosa attorno.
	float lume = male * (1.0 - crolla * 0.85);
	c *= 1.0 - 0.35 * lume;
	c += vec3(0.62, 0.17, 0.05) * exp(-max(r - raggio, 0.0) / (10.0 + 34.0 * lume)) * lume * (0.55 + 0.6 * polvere);
	if (eta > 0.0) {
		// La sfera di fuoco: nuvole che escono dal centro, sempre nuove, senza cuciture.
		float grande = 30.0 + 235.0 * (1.0 - exp(-eta * 0.42));
		float gas = 0.0, vene = 0.0, peso = 0.0;
		for (int i = 0; i < 3; i++) {
			float k = fract(t * 0.17 + float(i) / 3.0), s = exp(k * 1.7), w = sin(k * 3.1416);
			vec2 u = d / s * 0.045 + float(i) * 23.0;
			float a = nube(u + vec2(t * 0.02, 0.0));
			float g = nube(u * 2.1 + a * 2.4 + 5.0);
			gas += g * w; vene += pow(1.0 - abs(nube(u * 2.9 + g * 1.5 + 41.0) * 2.0 - 1.0), 4.0) * w; peso += w;
		}
		gas /= peso; vene /= peso;
		// Quel che resta si schiaccia sul piano dell'esplosione, come il bagliore di sempre.
		float tondo = r;
		r = length(d * vec2(1.0 - 0.18 * volo, 1.0 + 0.95 * volo));
		float bordo = r / grande + (gas - 0.5) * 0.75;
		float copre = smoothstep(1.05, 0.72, bordo);
		float freddo = mix(clamp(eta * 0.085, 0.0, 0.55), 0.62, volo);
		float calore = (1.18 - bordo * 0.95) + (gas - 0.45) * 1.15 + vene * 0.42 - freddo;
		calore += exp(-r / (16.0 + 26.0 * exp(-eta * 0.5))) * (0.95 - 0.45 * volo) + dentro * 0.30 * (0.6 + 0.8 * gas) - 0.30 * volo;
		vec3 f = fuoco(calore);
		// Dove si raffredda resta fumo viola, lo stesso delle luci di Zebes.
		f += vec3(0.20, 0.06, 0.24) * smoothstep(0.55, 0.05, calore) * smoothstep(0.30, 0.75, gas) * 0.9;
		// Alla fine la sfera si apre: al centro il resto, attorno un guscio di filamenti.
		float apre = volo;
		float guscio = exp(-pow((r - 118.0 - 18.0 * (gas - 0.5) * 4.0) / 52.0, 2.0));
		float dentro_resto = exp(-r / 34.0);
		copre *= mix(1.0, clamp(guscio * 0.55 * smoothstep(0.44, 0.68, gas) + dentro_resto * 0.8 + vene * guscio * 0.9, 0.0, 1.0), apre);
		c = mix(c, f, copre);
		c += vec3(0.95, 0.26, 0.42) * vene * guscio * apre * 0.45;
		c += vec3(0.60, 0.16, 0.42) * exp(-r / 60.0) * apre * 0.55;
		// Fili di plasma che scappano piu' in fretta del resto.
		float a = nube(v * 7.0 + 3.0), raggi = pow(onda(v * 13.0 + a * 4.0), 5.0) * 2.2;
		c += vec3(1.0, 0.62, 0.26) * raggi * exp(-max(r - grande * 0.55, 0.0) / (22.0 + grande * 0.35)) * exp(-eta * 0.55) * 1.1;
		// Lo scatto, bianco.
		c += vec3(1.0, 0.95, 0.86) * exp(-eta * 3.6) * (0.90 + 1.6 * exp(-tondo / 90.0));
		c += dentro * vec3(1.0, 0.76, 0.46) * (0.02 + 0.40 * exp(-r / 60.0));
		c *= 1.0 - 0.30 * volo;
	}
	// Il respiro prima dello scoppio: tutta la luce corre verso il centro.
	if (crolla > 0.0 && eta <= 0.0) {
		float g = pow(onda(v * 21.0 + 9.0), 6.0) * 3.0 * onda(vec2(r * 0.09 + t * 9.0, dot(v, vec2(3.0, 7.0)) * 5.0));
		c = c * (1.0 - 0.75 * crolla) + vec3(0.48, 0.66, 1.0) * g * crolla * exp(-r / 120.0) * 0.8;
	}
	COLOR = vec4(c * 0.5, 1.0);
}
"""

## Il pianeta: il suo disegno, le zolle che si staccano, la lava sotto e l'aria che brucia.
const PIANETA := """
uniform sampler2D foglio : filter_nearest, repeat_disable;
uniform float gonfia = 1.0;
vec3 caso3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// Le zolle: distanza dal bordo fra una e l'altra, e il numero di quella in cui siamo.
vec2 zolla(vec3 p) {
	vec3 i = floor(p), f = p - i;
	float a = 9.0, b = 9.0, chi = 0.0;
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) { for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z)), o = caso3(i + g + 60.0);
		float d = length(g + o - f);
		if (d < a) { b = a; a = d; chi = o.x * 7.0 + o.y * 3.0; } else if (d < b) { b = d; }
	} } }
	return vec2(b - a, fract(chi));
}
void fragment() {
	vec2 p = punto(), d = (p - centro) / (raggio * gonfia);
	float r = length(d);
	vec3 c = vec3(0.0);
	float pieno = 0.0;
	if (r < 1.0) {
		pieno = 1.0;
		vec3 n = vec3(d, sqrt(1.0 - r * r));
		float gira = t * 0.035, cg = cos(gira), sg = sin(gira);
		vec3 s = vec3(n.x * cg + n.z * sg, n.y, n.z * cg - n.x * sg);
		vec3 mosso = vec3(nube(s.xy * 3.1 + 3.0), nube(s.yx * 3.4 + 9.0 + s.z), nube(s.xy * 2.7 + 15.0 - s.z)) - 0.5;
		vec3 trito = vec3(nube(s.xy * 15.0 + 3.0), nube(s.yx * 16.0 + 9.0), nube(s.xy * 17.0 + 15.0)) - 0.5;
		vec3 storto = s + 0.62 * mosso + 0.085 * trito;
		vec2 z = zolla(storto * 1.9 + 4.0), k = zolla(storto * 5.6 + 11.0), kk = zolla(storto * 13.0 + 21.0);
		float vario = 0.35 + 1.3 * nube(s.xy * 4.0 + 50.0);
		// Le crepe partono da tre ferite e corrono sulla crosta.
		float ferita = min(min(length(s - normalize(vec3(-0.55, 0.45, 0.70))), length(s - normalize(vec3(0.62, -0.10, 0.78))) + 0.28), length(s - normalize(vec3(-0.10, -0.80, 0.58))) + 0.55);
		float arriva = smoothstep(0.0, 0.42, male * 2.75 - ferita);
		float largo = (0.010 + 0.085 * male * arriva) * vario;
		float crepa = smoothstep(largo + 0.03, largo * 0.35, z.x) * arriva;
		float fine = smoothstep((0.06 + 0.05 * male) * vario, 0.0, k.x) * smoothstep(0.20, 0.9, arriva * male * 1.5) + 0.55 * smoothstep(0.09 * vario, 0.0, kk.x) * smoothstep(0.45, 1.0, arriva * male * 1.3);
		// Il suo disegno, che trema zolla per zolla.
		vec2 uv = d * 49.0 + vec2(123.5, 121.0) + (vec2(z.y, fract(z.y * 7.3)) - 0.5) * 3.2 * arriva * male;
		vec3 b = texture(foglio, (floor(uv) + 0.5) / vec2(textureSize(foglio, 0))).rgb;
		float rilievo = nube(s.xy * 13.0 + s.z * 5.0) - 0.5;
		b *= 1.0 + rilievo * 0.55;
		b += vec3(0.050, 0.020, 0.060) * (1.0 - r);
		// La crosta si annerisce attorno alle ferite, e il bordo di ogni zolla prende luce da sotto.
		float cenere = clamp(arriva * (0.25 + male * 0.65), 0.0, 0.85);
		b = mix(b, b * vec3(0.34, 0.20, 0.24), cenere);
		b *= 1.0 - 0.45 * smoothstep(largo + 0.16, largo + 0.03, z.x) * arriva;
		c = b;
		float batte = 0.78 + 0.22 * sin(t * 7.0 + z.y * 30.0) * sin(t * 3.1 + s.x * 5.0);
		float flusso = nube(s.xy * 9.0 + vec2(t * 0.35, -t * 0.22) + s.z * 3.0);
		c += fuoco(0.55 + flusso * 0.45 + male * 0.55) * crepa * batte * 1.35;
		c += fuoco(0.32 + male * 0.45) * fine * batte * 0.62;
		// Laghi di lava: zolle intere che affondano, verso la fine.
		float lago = smoothstep(0.02, 0.10, male * 0.80 - 0.30 - z.y * 0.95) * smoothstep(largo, largo + 0.06, z.x);
		float bolle = nube(s.xy * 7.0 + vec2(flusso * 1.6, t * 0.4) + s.z * 4.0);
		c = mix(c, fuoco(0.28 + bolle * 0.62 + male * 0.30), lago * 0.92);
		// Il chiarore esce dalle crepe e si vede da lontano.
		c += vec3(0.85, 0.23, 0.05) * smoothstep(0.34, 0.0, z.x) * arriva * male * 0.42 * batte;
		c *= 0.62 + 0.38 * smoothstep(1.0, 0.80, r) + male * 0.3;
		c = mix(c, vec3(1.2, 1.05, 0.85), smoothstep(0.90, 1.0, male) * (0.06 + 0.22 * n.z) + crolla * 0.35);
	}
	// L'aria: viola, sottile, e poi strappata via in fiamme.
	float fuori = (r - 1.0) * raggio;
	vec2 v = d / max(r, 0.001);
	float lingue = nube(v * 5.0 + vec2(t * 0.5, -t * 0.3)) * nube(v * 11.0 + t * 0.8);
	float alta = 2.2 + male * (6.0 + 46.0 * lingue);
	float aria = exp(-max(fuori, 0.0) / alta) * step(0.0, fuori) + smoothstep(-5.0, 0.0, fuori) * step(fuori, 0.0) * 0.55;
	c += mix(vec3(0.60, 0.16, 0.66), vec3(1.0, 0.36, 0.10), smoothstep(0.1, 0.7, male)) * aria * (0.55 + male * 0.65) * (1.0 - crolla * 0.5);
	COLOR = vec4(c * 0.5, max(pieno, clamp(aria * 0.65, 0.0, 1.0)));
}
"""

## Davanti a tutto: anelli dell'onda d'urto, il lampo largo dell'orizzonte, i getti che bucano la crosta.
const DAVANTI := """
float anello(vec2 d, float gira, float schiaccia, float corre, float spesso, float seme) {
	float cg = cos(gira), sg = sin(gira);
	vec2 e = vec2(d.x * cg + d.y * sg, (d.y * cg - d.x * sg) * schiaccia);
	float r = length(e);
	vec2 v = e / max(r, 0.001);
	float grana = 0.35 + 0.65 * nube(v * 9.0 + seme) + 0.8 * pow(onda(v * 26.0 + seme), 4.0);
	float davanti = smoothstep(-0.25, 0.35, (e.y / max(r, 0.001)));
	return (exp(-pow((r - corre) / spesso, 2.0)) + 0.30 * exp(-max(corre - r, 0.0) / (spesso * 6.0)) * step(r, corre)) * grana * (0.45 + 0.55 * davanti);
}
void fragment() {
	vec2 p = punto(), d = p - centro;
	float r = length(d);
	vec2 v = d / max(r, 0.001);
	vec3 c = vec3(0.0);
	// I getti: uno alla volta, dalle ferite verso lo spazio.
	if (male > 0.0 && eta <= 0.0) {
		for (int i = 0; i < 9; i++) {
			float n = float(i), a = n * 2.3998 + 0.6 * caso(vec2(n, 3.0)) + t * 0.035, parte = smoothstep(0.14 + n * 0.085, 0.30 + n * 0.085, male);
			if (parte <= 0.0) { continue; }
			vec2 w = vec2(cos(a), sin(a));
			float lungo = dot(d, w), lato = dot(d, vec2(-w.y, w.x));
			if (lungo < 0.0) { continue; }
			float nasce = raggio * (0.55 + 0.42 * caso(vec2(n, 8.0)));
			float corsa = lungo - nasce, apre = 1.3 + max(corsa, 0.0) * (0.045 + 0.05 * caso(vec2(n, 5.0)));
			float mosso = nube(vec2(corsa * 0.06 - t * 3.2, n * 9.0 + lato * 0.12));
			float corpo = exp(-pow(lato / (apre * (0.7 + mosso * 0.7)), 2.0)) * smoothstep(-3.0, 3.0, corsa) * exp(-max(corsa, 0.0) / (18.0 + 92.0 * parte * male));
			c += (fuoco(0.42 + mosso * 0.55 + male * 0.25) * (0.45 + mosso * 0.8) + vec3(1.0, 0.8, 0.5) * exp(-pow(lato / 1.1, 2.0)) * 0.55) * corpo * parte * (1.0 - crolla);
		}
	}
	// Il filo di luce sull'orizzonte, quello di sempre.
	float filo = crolla * step(eta, 0.0) + (eta > 0.0 ? exp(-eta * 1.05) : 0.0);
	c += (vec3(0.40, 0.66, 1.0) * exp(-abs(d.y) / 1.5) + vec3(0.80, 0.93, 1.0) * exp(-abs(d.y) / 0.55)) * exp(-pow(d.x / (30.0 + 230.0 * filo), 2.0)) * filo * 1.15;
	if (eta > 0.0) {
		float via = 1.0 - exp(-eta * 0.62);
		vec3 freddo = vec3(0.55, 0.78, 1.0), caldo = vec3(1.0, 0.58, 0.30);
		c += mix(freddo, caldo, smoothstep(0.2, 1.8, eta)) * anello(d, 0.24, 3.4, 420.0 * via, 2.6 + eta * 4.5, 3.0) * exp(-eta * 0.50) * 1.5;
		float due = max(eta - 0.42, 0.0);
		c += mix(vec3(0.95, 0.80, 1.0), vec3(1.0, 0.36, 0.42), smoothstep(0.0, 1.5, due)) * anello(d, -0.52, 2.3, 330.0 * (1.0 - exp(-due * 0.55)), 2.2 + due * 4.0, 17.0) * exp(-due * 0.62) * step(0.001, due) * 1.2;
		float tre = max(eta - 2.4, 0.0);
		c += vec3(1.0, 0.74, 0.46) * anello(d, 0.08, 4.4, 460.0 * (1.0 - exp(-tre * 0.6)), 3.0 + tre * 5.0, 29.0) * exp(-tre * 0.62) * step(0.001, tre) * 1.4;
	}
	// Dentro la luce le onde continuano a passarci addosso.
	if (dentro > 0.0) {
		for (int i = 0; i < 2; i++) {
			float k = fract(t * 0.36 + float(i) * 0.5), giro = floor(t * 0.36 + float(i) * 0.5) + float(i) * 7.0;
			c += vec3(1.0, 0.90, 0.70) * anello(d, (caso(vec2(giro, 2.0)) - 0.5) * 1.5, 1.5 + 2.0 * caso(vec2(giro, 5.0)), 330.0 * k * (0.35 + 0.65 * k), 3.0 + 12.0 * k, giro) * dentro * (1.0 - k) * smoothstep(0.0, 0.12, k) * 0.75;
		}
	}
	c += vec3(1.0, 0.42, 0.62) * anello(d, 0.17, 3.7, 60.0 + volo * 74.0 + t * 1.5, 7.0, 5.0) * volo * 0.30;
	COLOR = vec4(c * 0.5, 1.0);
}
"""

## Migliaia di grani, tutti mossi dalla scheda grafica: braci, sassi, schegge di crosta.
const GRANI := """
uniform float tempo = -1.0;
uniform float roccia = 0.0;
varying vec4 chi;
varying float vita;
varying vec2 qui;
varying float acceso;
void vertex() {
	chi = INSTANCE_CUSTOM;
	float a = chi.x * 6.28318, seme = chi.w, tau, spazio;
	vec2 v = vec2(cos(a), sin(a) * mix(0.62, 1.0, step(0.45, fract(seme * 7.0))));
	vec2 dove; vec2 corsa; float g = 1.0;
	if (eta <= 0.0) {
		// Finche' il pianeta tiene, schizzano dalle ferite e ricadono.
		tau = fract(tempo * (0.22 + 0.30 * chi.z) + seme * 9.0) * 2.2;
		float da = floor(chi.x * 9.0), w = da * 2.3998 + 0.6 * fract(sin(da * 91.7) * 437.5) + t * 0.035 + (fract(seme * 31.0) - 0.5) * 1.1;
		vec2 u = vec2(cos(w), sin(w));
		float forza = (10.0 + 62.0 * chi.y) * (0.4 + male);
		dove = u * (raggio * 0.97 + forza * tau - 13.0 * tau * tau);
		corsa = u * (forza - 26.0 * tau);
		acceso = step(0.12 + da * 0.085 + seme * 0.1, male) * step(raggio * 0.96, length(dove)) * (1.0 - crolla);
		vita = 1.0 - tau / 2.2;
	} else {
		tau = eta;
		float forza = 14.0 + 250.0 * chi.y * chi.y;
		float freno = 1.0 - exp(-tau * 0.42);
		dove = v * (raggio * 0.8 * sqrt(fract(seme * 13.0)) + forza * freno * 2.1);
		corsa = v * forza * exp(-tau * 0.42);
		g = 1.0 + dot(dove, dove) * 0.00004 * roccia;
		vita = clamp(1.0 - tau / mix(3.0 + 9.0 * chi.z, 16.0 + 9.0 * chi.z, roccia), 0.0, 1.0);
		acceso = step(0.001, vita);
		if (roccia > 0.5 && fract(seme * 17.0) > 0.42) {
			float giro = tau * (0.075 + 0.085 * chi.y) + seme * 5.0, k = fract(giro);
			float a2 = fract(sin((floor(giro) + seme * 40.0) * 91.7) * 4375.5) * 6.28318, lon = 9.0 * exp(k * 3.9);
			dove = vec2(cos(a2), sin(a2) * 0.86) * lon;
			g = 0.25 + lon * 0.0135;
			acceso = step(1.2 + seme, tau) * (1.0 - step(0.55, volo) * step(0.55, fract(seme * 51.0)));
			vita = smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.90, 1.0, k));
		}
	}
	vec2 lungo = normalize(corsa + 0.0001);
	float l = roccia > 0.5 ? 0.0 : clamp(length(corsa) * 0.045, 0.0, 9.0);
	float m = roccia > 0.5 ? (1.3 + 4.6 * chi.z * chi.z * chi.z) * g : 0.55 + 0.45 * chi.z;
	qui = VERTEX * 2.0;
	vec2 q = roccia > 0.5 ? VERTEX * 2.0 * m : lungo * (VERTEX.x * (l + m * 2.0)) + vec2(-lungo.y, lungo.x) * VERTEX.y * m * 1.3;
	VERTEX = (centro + dove + q) * acceso - vec2(900.0) * (1.0 - acceso);
	at = VERTEX;
}
void fragment() {
	if (roccia > 0.5) {
		// Un macigno vero: spigoli, facce, e la grana di Zebes; gira su se stesso.
		float gira = t * (chi.z - 0.5) * 2.2 + chi.w * 30.0, cg = cos(gira), sg = sin(gira);
		vec2 g = vec2(qui.x * cg + qui.y * sg, qui.y * cg - qui.x * sg) * vec2(1.0, 1.0 + 0.55 * chi.y);
		float q = length(g);
		vec2 u = g / max(q, 0.01);
		float orlo = 0.60 + 0.42 * (onda(u * 1.7 + chi.w * 50.0) - 0.3) + 0.12 * (onda(u * 3.1 + chi.x * 50.0) - 0.5);
		if (q > orlo) { discard; }
		vec2 v = normalize(centro - at + 0.001);
		// Ogni faccia guarda da una parte sua: il gradiente di un rumore a grandi spigoli.
		vec2 f = g * 2.1 + chi.w * 20.0;
		vec2 faccia = vec2(onda(floor(f * 1.6) + 3.0), onda(floor(f * 1.6) + 11.0)) - 0.5;
		faccia = vec2(faccia.x * cg - faccia.y * sg, faccia.y * cg + faccia.x * sg);
		float grana_ = onda(g * 9.0 + chi.w * 70.0) - 0.5;
		float luce = dot(qui, v) * 1.05 + dot(faccia, v) * 0.55 + grana_ * 0.34;
		vec3 caldo = mix(vec3(1.0, 0.62, 0.30), vec3(0.95, 0.38, 0.48), volo);
		vec3 c = vec3(0.070, 0.038, 0.080) * (1.0 + grana_);
		c = mix(c, vec3(0.22, 0.095, 0.10), step(-0.12, luce));
		c = mix(c, caldo * 0.46, step(0.16, luce));
		c = mix(c, caldo * 0.80, step(0.42, luce));
		c = mix(c, caldo * 1.25, step(0.66, luce));
		COLOR = vec4(c * 0.5, smoothstep(0.0, 0.12, vita));
	} else {
		float coda = qui.x * 0.5 + 0.5;
		COLOR = vec4(fuoco(0.25 + vita * 1.05) * (0.25 + 0.9 * coda) * 0.62, 1.0) * smoothstep(0.0, 0.25, vita);
	}
}
"""

## L'occhio: raggi di luce fra le macerie, bagliore, bordi che si aprono di colore, e la grana di sempre.
const OCCHIO := """shader_type canvas_item;
render_mode unshaded;
uniform vec2 centro = vec2(0.5);
uniform float raggi = 0.0;
uniform float sfoca = 1.0;
uniform float apre = 0.0;
uniform float bianco = 0.0;
uniform float forte = 1.0;
%COMUNE%
vec3 v_edi(sampler2D s, vec2 u) { return texture(s, clamp(u, vec2(0.002), vec2(0.998))).rgb * 2.0; }
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE, u = UV, d = u - centro;
	vec3 c;
	c.r = v_edi(TEXTURE, u - d * apre * 0.010).r;
	c.g = v_edi(TEXTURE, u).g;
	c.b = v_edi(TEXTURE, u + d * apre * 0.010).b;
	// Il bagliore: tre cerchi, sempre piu' larghi.
	vec3 l = vec3(0.0);
	for (int i = 0; i < 18; i++) {
		float n = float(i), a = n * 2.3998, q = 2.2 + n * 1.25;
		vec3 s = v_edi(TEXTURE, u + vec2(cos(a), sin(a)) * q * px);
		l += s * smoothstep(0.55, 1.5, max(s.r, max(s.g, s.b))) * (1.25 - n / 18.0);
	}
	c += l * vec3(0.066, 0.052, 0.050) * sfoca;
	// I raggi: la luce del centro, tagliata da quel che ci passa davanti.
	if (raggi > 0.0) {
		vec3 g = vec3(0.0);
		float salta = caso(floor(u / px)) * 0.9, w = 1.0, peso = 0.0;
		for (int i = 0; i < 26; i++) {
			vec3 s = v_edi(TEXTURE, u - d * (float(i) + salta) / 26.0 * 0.86);
			g += s * smoothstep(0.70, 1.7, dot(s, vec3(0.4, 0.4, 0.2))) * w; peso += w; w *= 0.965;
		}
		c += g / peso * raggi * vec3(1.0, 0.78, 0.58);
	}
	c = mix(c, vec3(1.0, 0.965, 0.90) * 2.2, bianco);
	// Il chiaro non si brucia tutto: si piega piano verso il bianco.
	c = mix(c, 1.0 - exp(-c * 1.35), smoothstep(0.35, 1.0, max(c.r, max(c.g, c.b))));
	float ombra = 1.0 - 0.42 * smoothstep(0.42, 0.86, length((u - 0.5) * vec2(1.05, 0.92))) * (1.0 - bianco);
	COLOR = vec4(gradini(max(c, vec3(0.0)) * ombra * forte, u / px, 40.0), 1.0);
}
"""

var comune := ""
var foglio: Texture2D
var scena: SubViewport
var occhio: SubViewport
var mondo: Node2D
var spazio: Polygon2D
var pianeta: Polygon2D
var davanti: Polygon2D
var pezzi: Node2D
var braci: MultiMeshInstance2D
var sassi: MultiMeshInstance2D
var lente: Sprite2D
var esce: Sprite2D
var caso_ := RandomNumberGenerator.new()

var t := 0.0
var male := 0.0
var crolla := 0.0
var eta := -1.0
var dentro := 0.0
var volo := 0.0
var bianco := 0.0
var raggio := 97.0
var scossa := 0.0
var forte := 1.0
var spostato := Vector2.ZERO
var mezzo := CENTRO
## Le zolle: [forma, uv, dove (3), corsa (3), giro, gira, ribalta, ribalta_corsa, bordo, nata]
var zolle := []
var semi := PackedVector2Array()
var tagliate := []


func prepara(comune_: String, foglio_: Texture2D) -> void:
	comune = comune_
	foglio = foglio_
	caso_.seed = 1994
	scena = _vetro("ZebesScena")
	mondo = Node2D.new()
	mondo.scale = Vector2(FINE, FINE)
	mondo.position = -ORIGINE * float(FINE)
	scena.add_child(mondo)
	var tutto := Rect2(ORIGINE, Vector2(LARGA))
	spazio = _strato(SPAZIO, "", tutto)
	mondo.add_child(spazio)
	pianeta = _strato(PIANETA, "", tutto)
	pianeta.material.set_shader_parameter("foglio", foglio)
	mondo.add_child(pianeta)
	sassi = _grani(900, 1.0)
	mondo.add_child(sassi)
	pezzi = Node2D.new()
	pezzi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pezzi.draw.connect(_disegna)
	mondo.add_child(pezzi)
	braci = _grani(2200, 0.0)
	mondo.add_child(braci)
	davanti = _strato(DAVANTI, ", blend_add", tutto)
	mondo.add_child(davanti)
	occhio = _vetro("ZebesOcchio")
	lente = Sprite2D.new()
	lente.centered = false
	lente.texture = scena.get_texture()
	lente.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = OCCHIO.replace("%COMUNE%", comune)
	lente.material = m
	occhio.add_child(lente)
	esce = Sprite2D.new()
	esce.centered = false
	esce.texture = occhio.get_texture()
	esce.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	esce.position = ORIGINE
	esce.scale = Vector2.ONE / float(FINE)
	# Oltre i suoi bordi, il buio.
	var nero := Polygon2D.new()
	nero.color = Color.BLACK
	nero.polygon = PackedVector2Array([Vector2(-700, -300), Vector2(956, -300), Vector2(956, 524), Vector2(-700, 524)])
	add_child(nero)
	add_child(esce)
	_semina()
	_mostra()


func _vetro(nome: String) -> SubViewport:
	var v := SubViewport.new()
	v.name = nome
	v.size = LARGA * FINE
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(v)
	return v


func _materiale(codice: String, modo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	var testa := BASE.replace("%COMUNE%", comune).replace("%MODO%", modo)
	if codice.contains("void vertex()"):
		testa = testa.replace("void vertex() { at = VERTEX; }\n", "")
	m.shader.code = testa + codice
	return m


func _strato(codice: String, modo: String, dove: Rect2) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([dove.position, Vector2(dove.end.x, dove.position.y), dove.end, Vector2(dove.position.x, dove.end.y)])
	p.material = _materiale(codice, modo)
	return p


func _grani(quanti: int, roccia: float) -> MultiMeshInstance2D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = quanti
	mm.custom_aabb = AABB(Vector3(-2000, -2000, -1), Vector3(4000, 4000, 2))
	for i in quanti:
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso_.randf(), caso_.randf(), caso_.randf(), caso_.randf()))
	var n := MultiMeshInstance2D.new()
	n.multimesh = mm
	n.material = _materiale(GRANI, "" if roccia > 0.5 else ", blend_add")
	n.material.set_shader_parameter("roccia", roccia)
	return n


# ---------------------------------------------------------------- le zolle

## I semi delle zolle, sparsi sul disco: piu' fitti verso l'orlo, dove la sfera si vede di taglio.
func _semina() -> void:
	for i in ZOLLE:
		var r := sqrt((float(i) + 0.5) / float(ZOLLE))
		semi.append(Vector2.from_angle(float(i) * 2.39996 + caso_.randf() * 0.5) * minf(sin(r * PI * 0.5) * 0.98 + caso_.randf_range(-0.05, 0.05), 0.985))


## Ne taglia qualcuna per volta, mentre il pianeta ancora tiene: cosi' allo scoppio sono gia' pronte.
func _taglia(quante: int) -> void:
	while quante > 0 and tagliate.size() < semi.size():
		quante -= 1
		var io := semi[tagliate.size()]
		var forma := PackedVector2Array()
		for k in 28:
			forma.append(Vector2.from_angle(TAU * float(k) / 28.0))
		for altro in semi:
			if altro == io or altro.distance_squared_to(io) > 0.9:
				continue
			var n: Vector2 = (altro - io).normalized()
			var m: Vector2 = (altro + io) * 0.5
			var nuova := PackedVector2Array()
			for k in forma.size():
				var a := forma[k]
				var b := forma[(k + 1) % forma.size()]
				var da := (a - m).dot(n)
				var db := (b - m).dot(n)
				if da <= 0.0:
					nuova.append(a)
				if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
					nuova.append(a.lerp(b, da / (da - db)))
			forma = nuova
			if forma.size() < 3:
				break
		# Il taglio non e' un righello: ogni lato si spezza.
		var rotta := PackedVector2Array()
		for k in forma.size():
			var a := forma[k]
			var b := forma[(k + 1) % forma.size()]
			rotta.append(a)
			var l := a.distance_to(b)
			var tratti := clampi(int(l / 0.055), 1, 5)
			for j in range(1, tratti):
				var x := a.lerp(b, float(j) / float(tratti))
				var seme := fposmod(sin((x.x + x.y * 3.7) * 911.0) * 4375.0, 1.0) - 0.5
				rotta.append(x + (b - a).orthogonal().normalized() * seme * 0.045)
		tagliate.append([io, rotta])


func _stacca() -> void:
	_taglia(ZOLLE)
	for q in tagliate:
		var io: Vector2 = q[0]
		var forma: PackedVector2Array = q[1]
		if forma.size() < 3:
			continue
		var z := sqrt(maxf(1.0 - io.length_squared(), 0.0))
		var su := Vector3(io.x, io.y, z)
		var locale := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in forma:
			locale.append((p - io) * raggio)
			uv.append((DISCO + p * RAGGIO_DISCO) / foglio.get_size())
		if Geometry2D.triangulate_polygon(locale).is_empty():
			continue
		var spinta := caso_.randf_range(17.0, 40.0) * (1.0 + 0.55 * caso_.randf() * caso_.randf())
		var via := (su + Vector3(caso_.randf_range(-0.22, 0.22), caso_.randf_range(-0.22, 0.22), caso_.randf_range(-0.25, 0.15))).normalized() * spinta
		zolle.append([locale, uv, su * raggio, via, 0.0, caso_.randf_range(-0.75, 0.75), 0.0, caso_.randf_range(0.25, 1.1) * (1.0 if caso_.randf() < 0.5 else -1.0), caso_.randf(), eta])


## Dentro la luce le macerie continuano a passarci accanto.
func _un_altra() -> void:
	var q: Array = tagliate[caso_.randi() % tagliate.size()]
	var forma: PackedVector2Array = q[1]
	if forma.size() < 3:
		return
	var locale := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in forma:
		locale.append((p - q[0]) * raggio * 0.72)
		uv.append((DISCO + p * RAGGIO_DISCO) / foglio.get_size())
	if Geometry2D.triangulate_polygon(locale).is_empty():
		return
	var a := caso_.randf() * TAU
	var dove := Vector3(cos(a) * 26.0, sin(a) * 17.0, -190.0)
	var corsa := Vector3(cos(a) * caso_.randf_range(10.0, 26.0), sin(a) * caso_.randf_range(7.0, 19.0), caso_.randf_range(70.0, 120.0))
	zolle.append([locale, uv, dove, corsa, caso_.randf() * TAU, caso_.randf_range(-0.9, 0.9), caso_.randf() * TAU, caso_.randf_range(-1.3, 1.3), caso_.randf(), eta])


const OCCHIO_DA := 175.0

func _muovi(delta: float) -> void:
	var restano := []
	# Il primo istante e' lento: si vede il pianeta aprirsi.
	var passo := delta * lerpf(0.42, 1.35, smoothstep(0.35, 2.2, eta))
	for z in zolle:
		z[2] += z[3] * passo
		z[4] += z[5] * passo
		z[6] += z[7] * passo
		if z[2].z < OCCHIO_DA - 14.0 and Vector2(z[2].x, z[2].y).length() * _vicino(z[2].z) < 330.0:
			restano.append(z)
	zolle = restano
	zolle.sort_custom(func(a, b): return a[2].z < b[2].z)


func _vicino(z: float) -> float:
	return OCCHIO_DA / maxf(OCCHIO_DA - z, 8.0)


func _disegna() -> void:
	if zolle.is_empty():
		return
	var bianca := PackedColorArray([Color.WHITE])
	for z in zolle:
		var dove: Vector3 = z[2]
		var g := _vicino(dove.z)
		var qui := mezzo + spostato + Vector2(dove.x, dove.y) * g
		var di_taglio := maxf(absf(cos(z[6])), 0.22)
		var via := (mezzo + spostato - qui)
		var lontano := via.length()
		via = via / maxf(lontano, 0.01)
		var nata: float = eta - z[9]
		var calore := clampf(1.25 - nata * 0.20 - lontano * 0.0016, 0.18, 1.0) * lerpf(1.0, 0.75, volo)
		var svanisce := smoothstep(0.0, 0.5, nata) if z[9] > 1.0 else 1.0
		svanisce *= 1.0 - smoothstep(OCCHIO_DA - 60.0, OCCHIO_DA - 16.0, dove.z)
		if svanisce <= 0.01:
			continue
		var forma := PackedVector2Array()
		var sotto := PackedVector2Array()
		var orlo := PackedVector2Array()
		var asse := Transform2D(z[4], Vector2.ZERO) * Transform2D(Vector2(di_taglio, 0), Vector2(0, 1), Vector2.ZERO)
		var spesso: Vector2 = via * minf(5.5 * g, 11.0)
		for p in z[0]:
			var a: Vector2 = qui + asse * p * g
			forma.append(a)
			sotto.append(a + spesso)
			orlo.append(qui + spesso * 1.12 + asse * p * g * (1.0 + 1.6 / maxf(p.length(), 3.0)))
		if Geometry2D.triangulate_polygon(forma).is_empty():
			continue
		# Il ventre fuso, verso la luce; poi lo spessore della crosta; poi la sua faccia, col disegno di Zebes.
		var fuso := Color(1.0, 0.80, 0.42).lerp(Color(1.0, 0.30, 0.06), 1.0 - calore).lerp(Color(0.95, 0.30, 0.42), volo * 0.6)
		pezzi.draw_colored_polygon(orlo, Color(fuso.r * (0.35 + 0.55 * calore), fuso.g * (0.35 + 0.55 * calore), fuso.b * (0.35 + 0.55 * calore), svanisce))
		pezzi.draw_colored_polygon(sotto, Color(0.30 * calore + 0.05, 0.075 * calore + 0.02, 0.05, svanisce))
		var luce := (0.30 + 0.16 * absf(cos(z[6] + 0.6))) * lerpf(1.0, 0.55, dentro)
		pezzi.draw_polygon(forma, PackedColorArray([Color(luce * 1.05, luce * 0.86, luce * 0.90, svanisce)]), z[1], foglio)
		# Una vena ancora accesa, che la attraversa.
		if z[0].size() > 6:
			var n: int = z[0].size()
			var i0 := int(z[8] * float(n))
			var a0: Vector2 = forma[i0 % n]
			var a1: Vector2 = forma[(i0 + n / 2) % n]
			var meta: Vector2 = a0.lerp(a1, 0.5) + (a1 - a0).orthogonal() * (z[8] - 0.5) * 0.4
			var vena := Color(fuso.r * calore * 0.62, fuso.g * calore * 0.50, fuso.b * calore * 0.4, svanisce)
			pezzi.draw_polyline(PackedVector2Array([a0, a0.lerp(meta, 0.5) + via * 1.5 * g, meta, meta.lerp(a1, 0.5) - via * 1.2 * g, a1]), vena, maxf(0.6 * g, 0.5))


# ---------------------------------------------------------------- il tempo

## fase: 0 il pianeta cede, 1 scoppia, 2 dentro la luce, 3 fuori, con l'astronave. da: secondi da quando e' cominciata.
func passo(delta: float, fase: int, da: float) -> void:
	t += delta
	match fase:
		0:
			male = clampf((da - 0.9) / 5.4, 0.0, 1.0)
			# La vista si allontana, si ferma, e poi non puo' fare a meno di avvicinarsi.
			raggio = 58.0 + 41.0 * exp(-da * 1.5) + 7.0 * smoothstep(3.6, 6.8, da)
			scossa = 0.10 + male * male * 0.75
			_taglia(1)
		1:
			var stretto := 0.62
			if eta < 0.0:
				crolla = smoothstep(0.0, stretto * 0.8, da)
				male = 1.0
				raggio = lerpf(raggio, 47.0, 1.0 - exp(-delta * 5.5))
				scossa = maxf(scossa - delta * 1.6, 0.05)
				if da >= stretto:
					eta = 0.0001
					crolla = 0.0
					scossa = 1.6
					_stacca()
			dentro = smoothstep(4.6, 7.6, da)
		2:
			dentro = minf(dentro + delta * 0.5, 1.0)
		3:
			dentro = maxf(dentro - delta * 0.26, 0.0)
			volo = smoothstep(1.0, 5.2, da)
	if eta > 0.0:
		eta += delta
		scossa = maxf(scossa - delta * 0.42, 0.10 + 0.12 * dentro)
		if fase == 3:
			scossa = maxf(0.10 - da * 0.03, 0.0)
		if (fase == 1 and da > 3.6) or fase == 2 or (fase == 3 and da < 2.2):
			prossima -= delta
			if prossima <= 0.0:
				prossima = caso_.randf_range(0.10, 0.26)
				_un_altra()
		_muovi(delta)
	bianco = 0.0
	if eta > 0.0:
		bianco = 0.92 * exp(-eta * 8.0) + 0.03 * dentro
	_mostra()


var prossima := 0.0

func _mostra() -> void:
	var f := scossa * scossa * 2.6
	spostato = Vector2(sin(t * 47.0) + 0.6 * sin(t * 81.0 + 1.0), sin(t * 59.0 + 2.0) + 0.6 * sin(t * 97.0)) * f
	var centro := mezzo + spostato
	pianeta.visible = eta < 0.0
	davanti.visible = true
	for n in [spazio, pianeta, davanti, braci, sassi]:
		var m: ShaderMaterial = n.material
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("centro", centro)
		m.set_shader_parameter("raggio", raggio)
		m.set_shader_parameter("male", male)
		m.set_shader_parameter("crolla", crolla)
		m.set_shader_parameter("eta", eta)
		m.set_shader_parameter("dentro", dentro)
		m.set_shader_parameter("volo", volo)
	for n in [braci, sassi]:
		n.material.set_shader_parameter("tempo", t)
	pianeta.material.set_shader_parameter("gonfia", 1.0 + 0.03 * male * male * (1.0 + 0.4 * sin(t * 13.0)))
	var l: ShaderMaterial = lente.material
	l.set_shader_parameter("centro", (centro - ORIGINE) / Vector2(LARGA))
	l.set_shader_parameter("raggi", (0.50 * male * (1.0 - crolla)) if eta < 0.0 else 0.95 * exp(-eta * 0.16) * (1.0 - 0.45 * dentro) * (1.0 - 0.5 * volo) + 0.18)
	l.set_shader_parameter("apre", scossa * 0.8 + crolla)
	l.set_shader_parameter("bianco", bianco)
	l.set_shader_parameter("sfoca", 1.0 if eta > 0.0 else 0.35 + 0.65 * male)
	l.set_shader_parameter("forte", forte)
	pezzi.queue_redraw()
