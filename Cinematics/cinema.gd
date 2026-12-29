extends Node
## Cinema per Super Metroid: Rebirth. Due cose, che si vedono e si sentono e basta: tempi e gioco restano gli stessi.
## 1. Il volo verso Zebes: spazio profondo, pianeta con atmosfera, nubi e fulmini, scia dei motori, ingresso nell'atmosfera.
## 2. Nell'introduzione, in italiano, Samus legge il suo racconto mentre le parole si scrivono.

const LUCE := Vector3(-0.1, -0.78, 0.6)
const COMUNE := """
float caso(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float onda(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}
float nube(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * onda(p); p = p * 2.03 + vec2(17.3, 9.1); a *= 0.5; }
	return s / 0.9375;
}
float trama(vec2 p) {
	ivec2 c = ivec2(mod(floor(p), 4.0));
	const float T[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (T[c.y * 4 + c.x] + 0.5) / 16.0 - 0.5;
}
vec3 gradini(vec3 c, vec2 p, float quanti) { return floor(c * quanti + 0.5 + trama(p) * 0.62) / quanti; }
"""
## Lo spazio dietro a tutto: una nebulosa scura e tre piani di stelle, i piu' vicini piu' veloci.
const CIELO := """shader_type canvas_item;
render_mode unshaded;
uniform float t = 0.0;
uniform float forte = 0.0;
uniform float scorre = 0.0;
uniform float spinta = 0.0;
uniform vec2 pianeta = vec2(124.0, 99.0);
varying vec2 at;
void vertex() { at = VERTEX; }
""" + COMUNE + """
float stelle(vec2 p, float cella, float quante, float seme) {
	vec2 i = floor(p / cella), f = p - i * cella;
	float r = caso(i + seme);
	vec2 dove = floor(vec2(caso(i + seme + 3.7), caso(i + seme + 9.2)) * (cella - 2.0)) + 1.0;
	vec2 d = abs(floor(f) - dove);
	float luccica = 0.55 + 0.45 * sin(t * (0.8 + r * 2.4) + r * 40.0);
	float punto = step(d.x + d.y, 0.5) + step(d.x + d.y, 1.5) * step(0.93, r) * 0.35 * luccica;
	return punto * step(1.0 - quante, r) * luccica;
}
void fragment() {
	vec2 p = floor(at) + 0.5;
	vec2 fuori = p - pianeta;
	vec2 q = p - vec2(t * 0.35, scorre * 0.10);
	float n = nube(q * 0.011 + vec2(0.0, t * 0.0025));
	float m = nube(q * 0.021 + n * 1.7 + 7.0);
	float d = fuori.y * 0.86 - fuori.x * 0.42 + 18.0;
	float banda = exp(-d * d / 5200.0);
	vec3 c = mix(vec3(0.085, 0.030, 0.155), vec3(0.300, 0.085, 0.130), smoothstep(0.30, 0.75, m)) * smoothstep(0.30, 0.80, n) * (0.30 + 1.15 * banda);
	c += vec3(0.050, 0.075, 0.160) * smoothstep(0.55, 0.85, nube(q * 0.016 + 31.0)) * (1.0 - banda * 0.6);
	c *= 0.35 + 0.65 * smoothstep(0.35, 0.62, nube(q * 0.03 - n * 2.0 + 60.0));
	c += vec3(0.170, 0.062, 0.024) * exp(-max(length(fuori) - 50.0, 0.0) / 46.0);
	c = gradini(c, p, 44.0);
	c += vec3(0.55, 0.52, 0.80) * stelle(q, 19.0, 0.42, 1.0) * 0.55;
	c += vec3(0.95, 0.80, 0.72) * stelle(p - vec2(t * 0.9, scorre * 0.22), 37.0, 0.40, 5.0) * 0.75;
	c += vec3(0.80, 0.88, 1.00) * stelle(p - vec2(t * 1.9, scorre * 0.40), 71.0, 0.45, 11.0);
	COLOR = vec4(c * forte, 1.0);
}
"""
## Il pianeta: il disegno originale, e sopra nubi che girano, la notte con i suoi fulmini e le vene di lava, l'aria che prende la luce.
const PIANETA := """shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D disegno : filter_nearest, repeat_disable;
uniform float t = 0.0;
uniform float forte = 0.0;
uniform float grande = 1.0;
uniform vec4 colpo = vec4(0.0, 0.0, -1.0, 0.0);
const vec2 CENTRO = vec2(-12.5, -12.3);
const float RAGGIO = 51.6;
varying vec2 at;
void vertex() { at = VERTEX; }
""" + COMUNE + """
void fragment() {
	vec2 p = floor(at) + 0.5;
	vec2 u = (p - CENTRO) / (RAGGIO * grande);
	float r = length(u);
	vec3 L = normalize(vec3(-0.10, -0.78, 0.60));
	vec3 c = vec3(0.0);
	float a = 0.0;
	float vicino = 1.0 / (RAGGIO * grande);
	if (r < 1.0 + vicino * 0.5) {
		float z = sqrt(max(1.0 - r * r, 0.0));
		vec3 n = vec3(u, z);
		vec2 riga = clamp((u * RAGGIO + vec2(51.5, 51.7)) / 104.0, vec2(0.002), vec2(0.998));
		vec4 base = texture(disegno, riga);
		c = base.rgb * base.a;
		a = 1.0;
		float luce = dot(n, L);
		// L'asse e' un po' inclinato, come le correnti del disegno.
		vec2 g = vec2(n.x * 0.94 + n.y * 0.34, n.y * 0.94 - n.x * 0.34);
		float lat = asin(clamp(g.y, -1.0, 1.0));
		float lon = atan(g.x, max(z, 0.02)) + t * (0.020 + 0.010 * cos(lat * 3.0));
		vec2 s = vec2(lon * 2.1, lat * 5.6);
		s += (vec2(onda(s * 1.6 + 3.0), onda(s * 1.6 + 21.0)) - 0.5) * 1.1;
		float alto = nube(s), ombra = nube(s + vec2(0.10, 0.32));
		float copre = smoothstep(0.50, 0.74, alto) * smoothstep(0.02, 0.25, z);
		float giorno = smoothstep(-0.12, 0.55, luce);
		c *= 1.0 - 0.38 * smoothstep(0.50, 0.74, ombra) * giorno * forte;
		c = mix(c, vec3(1.00, 0.80, 0.52) * (0.10 + 0.98 * giorno), copre * 0.50 * giorno * forte);
		float notte = smoothstep(0.16, -0.42, luce);
		// Vene di lava nella notte, dove sotto c'e' Norfair.
		float vena = 1.0 - abs(nube(vec2(atan(g.x, max(z, 0.02)) * 3.4, lat * 4.6) + 40.0) * 2.0 - 1.0);
		vena = smoothstep(0.90, 0.99, vena) * smoothstep(0.35, 0.65, onda(vec2(g.x * 3.0 + 2.0, g.y * 3.0)));
		c += vec3(1.10, 0.26, 0.06) * vena * notte * (0.55 + 0.30 * sin(t * 1.3 + g.x * 7.0)) * z * forte;
		// Temporali: un lampo sotto le nubi, due o tre battiti e poi buio.
		for (int i = 0; i < 3; i++) {
			float passo = t * 0.62 + float(i) * 0.37, giro = floor(passo), eta = fract(passo);
			vec2 dove = vec2(caso(vec2(giro, float(i) + 1.0)) * 1.3 - 0.65, 0.22 + caso(vec2(giro + 5.0, float(i))) * 0.55);
			float batte = step(eta, 0.05) + step(0.09, eta) * step(eta, 0.13) * 0.8 + exp(-max(eta - 0.13, 0.0) * 22.0) * step(0.13, eta) * 0.5;
			float qui = exp(-dot(u - dove, u - dove) / 0.018);
			c += vec3(0.66, 0.60, 1.15) * batte * qui * (0.40 + 1.10 * alto) * step(0.30, caso(vec2(giro, float(i) + 9.0))) * notte * forte;
		}
		// L'aria vista di taglio, contro la luce.
		float orlo = pow(r, 7.0) * smoothstep(-0.42, 0.55, luce);
		c += mix(vec3(0.62, 0.16, 0.10), vec3(1.00, 0.66, 0.34), smoothstep(0.0, 0.7, luce)) * orlo * 0.70 * forte;
		// Il contorno nero del disegno, verso il sole, si scioglie nella luce.
		float filo = smoothstep(0.90, 0.99, r) * smoothstep(-0.30, 0.45, luce) * forte;
		c = max(c, mix(vec3(0.60, 0.17, 0.09), vec3(1.00, 0.74, 0.42), smoothstep(0.05, 0.62, luce)) * filo);
		// Dove l'astronave entra: un bagliore e un'onda che si allarga fra le nubi.
		if (colpo.z >= 0.0) {
			float q = length((p - colpo.xy) * vec2(1.0, 1.5));
			float onda_q = colpo.z * 15.0, resta = exp(-colpo.z * 1.15);
			c += vec3(1.00, 0.62, 0.30) * exp(-q * q / (14.0 + colpo.z * 60.0)) * exp(-colpo.z * 2.1) * 1.5;
			c += vec3(1.00, 0.70, 0.42) * exp(-pow((q - onda_q) / 2.2, 2.0)) * resta * 0.55 * (0.5 + alto);
		}
	} else {
		float fuori = (r - 1.0) * RAGGIO * grande;
		float verso = dot(u / r, normalize(L.xy));
		float lato = smoothstep(-0.55, 0.85, verso);
		float alba = exp(-pow(length((u / r - normalize(vec2(0.42, -0.90)))), 2.0) * 7.0) * smoothstep(1.03, 1.22, grande);
		c = (vec3(1.00, 0.50, 0.21) * exp(-fuori / 3.2) * 0.62 + vec3(0.62, 0.20, 0.15) * exp(-fuori / 11.0) * 0.36 + vec3(0.26, 0.09, 0.20) * exp(-fuori / 30.0) * 0.34) * lato * forte;
		c += (vec3(1.00, 0.78, 0.48) * exp(-fuori / 2.6) * 0.75 + vec3(1.00, 0.46, 0.20) * exp(-fuori / 14.0) * 0.38) * alba * forte;
	}
	c = gradini(c, p, 30.0);
	COLOR = vec4(max(c, vec3(0.0)), a);
}
"""
## La scia dei motori: da vicino a noi fino all'astronave, larga dove e' vicina e sottile laggiu'.
const SCIA := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 passi[20];
uniform float t = 0.0;
uniform vec4 motore = vec4(0.0);
uniform float calore = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
""" + COMUNE + """
void fragment() {
	vec2 p = floor(at) + 0.5;
	vec3 c = vec3(0.0);
	float scia = 0.0, anima = 0.0;
	for (int i = 0; i < 19; i++) {
		vec4 a = passi[i], b = passi[i + 1];
		if (a.w <= 0.0 || b.z <= 0.0) { continue; }
		vec2 ab = b.xy - a.xy;
		float k = clamp(dot(p - a.xy, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float largo = max(mix(a.z, b.z, k), 0.6), lontano = length(p - a.xy - ab * k), e = mix(a.w, b.w, k);
		scia = max(scia, exp(-pow(lontano / largo, 2.0) * 1.1) * e);
		anima = max(anima, exp(-pow(lontano / max(largo * 0.34, 0.55), 2.0)) * e);
	}
	float grana = 0.72 + 0.28 * onda(p * 0.22 + vec2(-t * 9.0, t * 4.0));
	c += vec3(0.20, 0.30, 0.95) * scia * 0.55 * grana + vec3(0.62, 0.86, 1.00) * anima * 0.70 * grana;
	if (motore.z > 0.0) {
		vec2 d = (p - motore.xy) / motore.z;
		float q = dot(d, d);
		float vibra = 0.86 + 0.14 * sin(t * 47.0) * sin(t * 31.0 + 1.0);
		c += (vec3(0.90, 0.97, 1.00) * exp(-q * 2.6) * 0.85 + vec3(0.26, 0.44, 1.00) * exp(-q * 0.42) * 0.50) * motore.w * vibra;
		// Un riflesso largo e basso, come in un obiettivo.
		c += vec3(0.30, 0.50, 1.00) * exp(-abs(p.y - motore.y) * 1.1) * exp(-abs(p.x - motore.x) / (26.0 + motore.z * 1.6)) * 0.42 * motore.w * vibra;
		c += vec3(1.00, 0.45, 0.14) * exp(-q * 0.28) * calore * 0.95 + vec3(1.00, 0.86, 0.62) * exp(-q * 1.4) * calore;
	}
	COLOR = vec4(gradini(c, p, 22.0), 1.0);
}
"""
## In fondo a tutto, i bordi scuriscono e il centro prende il colore del pianeta.
const OBIETTIVO := """shader_type canvas_item;
render_mode unshaded, blend_mul;
uniform float forte = 0.0;
uniform vec2 mezzo = vec2(128.0, 112.0);
uniform vec2 meta = vec2(213.0, 120.0);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 u = (floor(at) + 0.5 - mezzo) / meta;
	float v = 1.0 - 0.55 * smoothstep(0.55, 1.35, length(u * vec2(0.92, 1.0)));
	COLOR = vec4(mix(vec3(1.0), vec3(v, v * 0.985, v), forte), 1.0);
}
"""

var orologio := 0.0
var cerca := 0
var volo := {}
var racconto := {}


func _init() -> void:
	# Prima che il gioco legga le mod: i nomi nella pagina MODS, nella sua lingua.
	if FileAccess.file_exists("res://nomi.gd"):
		load("res://nomi.gd").scrivi()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 900
	process_physics_priority = 100000
	_prepara_voce()
	if FileAccess.file_exists("res://keiko.gd"):
		add_child(load("res://keiko.gd").new())
	if FileAccess.file_exists("res://terra.gd"):
		add_child(load("res://terra.gd").new())
	# L'arrivo e la fuga dalla colonia stanno in un file loro.
	if FileAccess.file_exists("res://colonia.gd"):
		var colonia: Node = load("res://colonia.gd").new()
		colonia.set("cinema", self)
		add_child(colonia)
		# E la fine di Zebes, che ne prende il mestiere.
		if FileAccess.file_exists("res://finale.gd"):
			var finale: Node = load("res://finale.gd").new()
			finale.set("cinema", self)
			add_child(finale)


## Dov'era e dov'e' l'astronave: sopra i 60 fotogrammi il gioco la fa scivolare fra un passo e l'altro, e i motori vanno con lei.
func _physics_process(_delta: float) -> void:
	if not volo.is_empty() and is_instance_valid(volo.quadro):
		var nave := volo.quadro.get_node_or_null("Floor") as Node2D
		if nave != null:
			volo.era = volo.get("sta", nave.transform)
			volo.sta = nave.transform


func _process(delta: float) -> void:
	orologio += delta
	if not volo.is_empty() and not is_instance_valid(volo.quadro):
		if volo.has("nave") and is_instance_valid(volo.nave):
			volo.nave.queue_free()
		volo = {}
	if not racconto.is_empty() and not is_instance_valid(racconto.parole):
		racconto = {}
		_taci()
	if volo.is_empty() and racconto.is_empty():
		cerca -= 1
		if cerca > 0:
			return
		cerca = 5
		var gioco := get_tree().root.get_node_or_null("GameLoop/Picture")
		if gioco == null:
			return
		for modo in gioco.get_children():
			if modo.has_node("Picture/Zebes") and modo.has_node("Picture/Sprites"):
				volo = { quadro = modo.get_node("Picture"), nato = false }
			elif modo.has_node("Pages/Narration/Words"):
				racconto = { parole = modo.get_node("Pages/Narration/Words"), testo = "" }
	var meta := -8.5 if voce != null and voce.playing else 0.0
	if piano != meta:
		piano = move_toward(piano, meta, delta * 16.0)
		_posto(piano)
	if not volo.is_empty():
		_vola(delta)
	if not racconto.is_empty():
		_racconta()


# ---------------------------------------------------------------- il volo

func _strato(nome: String, codice: String, dove: Rect2) -> Polygon2D:
	var s := Polygon2D.new()
	s.name = nome
	s.polygon = PackedVector2Array([dove.position, Vector2(dove.end.x, dove.position.y), dove.end, Vector2(dove.position.x, dove.end.y)])
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = codice
	s.material = m
	return s


func _monta_volo(pianeta: Node2D) -> void:
	var quadro: Node = volo.quadro
	var tutto := Rect2(-300, -60, 856, 344)
	volo.cielo = _strato("CinemaCielo", CIELO, tutto)
	quadro.add_child(volo.cielo)
	quadro.move_child(volo.cielo, quadro.get_node("Sprites").get_index())
	volo.pianeta = null
	volo.polvere = Node2D.new()
	volo.polvere.name = "CinemaPolvere"
	volo.polvere.material = CanvasItemMaterial.new()
	volo.polvere.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	volo.polvere.draw.connect(_disegna_polvere)
	quadro.add_child(volo.polvere)
	volo.scia = _strato("CinemaScia", SCIA, tutto)
	quadro.add_child(volo.scia)
	volo.obiettivo = _strato("CinemaObiettivo", OBIETTIVO, tutto)
	quadro.add_child(volo.obiettivo)
	volo.nome_pianeta = pianeta
	volo.eta = 0.0
	volo.forte = 0.0
	volo.grande = 1.0
	volo.passi = []
	volo.colpo = -1.0
	volo.sceso = 0.0
	volo.corsa = 0.0
	volo.ultimo = Vector2.ZERO
	volo.partita = -1.0
	volo.nato = true


## Il pianeta nuovo sopra il suo: solo quando il gioco ha caricato il disegno, che puo' arrivare qualche fotogramma dopo.
func _monta_pianeta() -> void:
	var disegno := _disegno(volo.nome_pianeta.get_node_or_null("Visual"))
	if disegno == null:
		return
	volo.pianeta = _strato("CinemaPianeta", PIANETA, Rect2(-132, -132, 240, 240))
	volo.pianeta.material.set_shader_parameter("disegno", disegno)
	volo.nome_pianeta.add_child(volo.pianeta)
	volo.velo = 0.0


## Il disegno del pianeta, quello che il gioco sta mostrando: cosi' una mod che lo cambia vale anche qui.
func _disegno(visto: Node) -> Texture2D:
	if visto == null:
		return null
	for nome in ["_texture", "texture", "Texture"]:
		var t = visto.get(nome)
		if t is Texture2D:
			# Il gioco tiene i disegni ritagliati da fogli grandi: qui ne serve uno tutto suo.
			var foglio: Image = t.get_image()
			return ImageTexture.create_from_image(foglio) if foglio != null else null
	return null


func _vola(delta: float) -> void:
	var quadro: Node = volo.quadro
	if not volo.nato:
		var pianeta := quadro.get_node_or_null("Sprites/planet")
		if pianeta == null:
			return
		_monta_volo(pianeta)
	volo.eta += delta
	volo.forte = minf(volo.forte + delta / 1.6, 1.0)
	var forte: float = smoothstep(0.0, 1.0, volo.forte)
	# Alla fine tutto scorre via, sempre piu' in fretta; quando il pianeta e' uscito, il suo alone lo segue.
	if is_instance_valid(volo.nome_pianeta):
		var ora: float = volo.nome_pianeta.position.y - 111.0
		if ora != volo.sceso:
			volo.corsa = (ora - volo.sceso) / maxf(delta, 0.001)
		volo.sceso = ora
	else:
		volo.sceso += volo.corsa * delta
	var sceso: float = volo.sceso
	var nave := quadro.get_node("Floor") as Node2D
	var vola: bool = nave.visible
	var motore := Vector4.ZERO
	var calore := 0.0
	if vola:
		if volo.partita < 0.0:
			volo.partita = volo.eta
		var posto := nave.transform
		if get_tree().physics_interpolation and volo.has("era"):
			posto = volo.era.interpolate_with(volo.sta, Engine.get_physics_interpolation_fraction())
		var scala := posto.get_scale().x
		if not volo.has("nave"):
			volo.nave = load("res://nave.gd").new()
			add_child(volo.nave)
			volo.nave.prepara(self, quadro, nave, true)
		# Nel vuoto fila liscia; quando tocca l'aria di Zebes comincia a ballare, e si arroventa.
		var aria := smoothstep(0.10, 0.045, scala)
		volo.nave.colore = aria * 0.8
		posto = volo.nave.passo(delta, true, 1.25 + 0.4 * aria, 0.35 + 0.9 * aria)
		var qui := posto * Vector2(56.0, 31.0)
		volo.ultimo = qui
		volo.passi.push_front([qui, scala, volo.eta])
		calore = smoothstep(0.075, 0.034, scala)
		var luce := clampf(1.15 - scala * 0.055, 0.35, 1.0)
		motore = Vector4(qui.x, qui.y, clampf(scala * 12.0, 1.5, 120.0), luce * 0.72)
	elif volo.partita >= 0.0 and volo.colpo < 0.0:
		volo.colpo = 0.0
	if not vola and volo.has("nave"):
		volo.nave.resta(delta)
	if volo.colpo >= 0.0:
		volo.colpo += delta
	while volo.passi.size() > 0 and volo.eta - volo.passi[-1][2] > 1.5:
		volo.passi.pop_back()
	# Venti punti della scia, presi a distanze uguali nel tempo.
	var punti := PackedVector4Array()
	for i in 20:
		var j := int(round(float(i) / 19.0 * float(volo.passi.size() - 1))) if volo.passi.size() > 1 else -1
		if j < 0 or volo.has("nave"):
			punti.append(Vector4.ZERO)
			continue
		var passo: Array = volo.passi[j]
		var vecchio: float = (volo.eta - passo[2]) / 1.5
		punti.append(Vector4(passo[0].x, passo[0].y, clampf(passo[1] * 8.0, 0.7, 34.0), pow(1.0 - vecchio, 1.6) * clampf(1.2 - passo[1] * 0.10, 0.0, 1.0)))
	var m: ShaderMaterial = volo.scia.material
	m.set_shader_parameter("passi", punti)
	m.set_shader_parameter("t", volo.eta)
	m.set_shader_parameter("motore", motore)
	m.set_shader_parameter("calore", calore)
	# Mentre voliamo, il pianeta ci viene incontro.
	if volo.partita >= 0.0:
		volo.grande = 1.0 + 0.24 * smoothstep(0.0, 1.0, clampf((volo.eta - volo.partita) / 10.0, 0.0, 1.0))
	m = volo.cielo.material
	m.set_shader_parameter("t", volo.eta)
	m.set_shader_parameter("forte", forte)
	m.set_shader_parameter("scorre", sceso)
	m.set_shader_parameter("pianeta", Vector2(124.0, 99.0 + sceso))
	if volo.pianeta == null and is_instance_valid(volo.nome_pianeta):
		_monta_pianeta()
	if volo.pianeta != null and is_instance_valid(volo.pianeta):
		volo.velo = minf(volo.velo + delta / 1.6, 1.0)
		m = volo.pianeta.material
		m.set_shader_parameter("t", volo.eta)
		m.set_shader_parameter("forte", smoothstep(0.0, 1.0, volo.velo))
		m.set_shader_parameter("grande", volo.grande)
		var dove: Vector2 = volo.ultimo - volo.nome_pianeta.position if is_instance_valid(volo.nome_pianeta) else Vector2.ZERO
		m.set_shader_parameter("colpo", Vector4(dove.x if volo.colpo < 0.1 else volo.get("dove_x", dove.x), dove.y if volo.colpo < 0.1 else volo.get("dove_y", dove.y), volo.colpo, 0.0))
		if volo.colpo >= 0.0 and not volo.has("dove_x"):
			volo.dove_x = dove.x
			volo.dove_y = dove.y
	m = volo.obiettivo.material
	m.set_shader_parameter("forte", forte)
	volo.polvere.queue_redraw()
	# Sempre sopra a tutto, anche se il gioco rimette l'astronave in cima.
	for nome in ["polvere", "scia"]:
		quadro.move_child(volo[nome], -1)
	if volo.has("nave"):
		volo.nave.ordina()
	quadro.move_child(volo.obiettivo, -1)


## Grani di polvere che ci passano accanto, dal pianeta verso di noi: danno la velocita'.
func _disegna_polvere() -> void:
	if volo.is_empty() or volo.partita < 0.0:
		return
	var corre: float = volo.eta - volo.partita
	var spinta := smoothstep(0.0, 1.0, corre) * (1.0 - smoothstep(6.0, 9.5, corre))
	if spinta <= 0.0:
		return
	var centro := Vector2(124.0, 99.0)
	for i in 54:
		var a := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var b := fposmod(sin(float(i) * 78.233) * 12543.123, 1.0)
		var k := fposmod(b + corre * (0.16 + a * 0.22), 1.0)
		var verso := Vector2.from_angle(a * TAU * 7.0)
		var lontano := 58.0 + k * k * 260.0
		var dove := (centro + verso * lontano).floor()
		var lungo := int(1.0 + k * k * 7.0)
		for j in lungo:
			var e := spinta * k * 0.95 * (1.0 - float(j) / float(lungo))
			volo.polvere.draw_rect(Rect2((dove - verso * float(j)).floor(), Vector2.ONE), Color(0.62, 0.70, 1.0) * e)


# ---------------------------------------------------------------- la voce

const PAGINE := ["intro_zebes_battle", "intro_hatched_larva", "intro_delivery_to_ceres", "intro_scientists_findings", "intro_distress_signal", "intro_ceres_under_attack"]
var testi := {}
var voce: AudioStreamPlayer = null
var sfuma: Tween = null
var forza := 1.0
var piano := 0.0


func _prepara_voce() -> void:
	var qui := OS.get_executable_path().get_base_dir()
	var letto = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("assets/languages/italian.json")))
	if not (letto is Dictionary):
		return
	for i in PAGINE.size():
		var file := qui.path_join("voce/pagina%d.ogg" % (i + 1))
		if FileAccess.file_exists(file) and letto.has(PAGINE[i]):
			testi[_nudo(letto[PAGINE[i]])] = file
	voce = AudioStreamPlayer.new()
	voce.name = "Voce"
	add_child(voce)


func _nudo(s: String) -> String:
	return s.replace("\n", " ").replace("\r", "").strip_edges()


## La voce suona forte come i suoni del gioco, e la musica le fa posto finche' parla.
func _volumi() -> void:
	var gioco := get_tree().root.get_node_or_null("GameLoop")
	var musica: AudioStreamPlayer = null
	forza = 1.0
	if gioco != null:
		for p in gioco.find_children("*", "AudioStreamPlayer", true, false):
			if p.name == "MusicSoundEffects":
				forza = p.volume_linear
			elif p.name == "Music":
				musica = p
	if musica != null:
		var i := AudioServer.get_bus_index("CinemaMusica")
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, "CinemaMusica")
			AudioServer.set_bus_send(i, AudioServer.get_bus_name(0))
		musica.bus = "CinemaMusica"


func _posto(quanto: float) -> void:
	var i := AudioServer.get_bus_index("CinemaMusica")
	if i >= 0:
		AudioServer.set_bus_volume_db(i, quanto)


func _taci() -> void:
	if voce == null or not voce.playing:
		return
	if sfuma != null:
		sfuma.kill()
	sfuma = create_tween()
	sfuma.tween_property(voce, "volume_db", -50.0, 0.25)
	sfuma.tween_callback(voce.stop)


func _racconta() -> void:
	if voce == null:
		return
	var scritto = racconto.parole.get("Text")
	if scritto == null:
		scritto = racconto.parole.get("text")
	if scritto == null or scritto == racconto.testo:
		return
	racconto.testo = scritto
	var file = testi.get(_nudo(scritto))
	if file == null:
		_taci()
		return
	if sfuma != null:
		sfuma.kill()
	voce.stream = AudioStreamOggVorbis.load_from_file(file)
	_volumi()
	voce.volume_linear = forza
	voce.play()
