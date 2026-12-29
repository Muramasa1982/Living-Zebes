extends Node
## La colonia spaziale, con la stessa cura del volo verso Zebes: l'arrivo di Samus alla stazione attaccata, e la fuga mentre esplode.
## Si vede e basta: tempi, musica e gioco restano quelli. La chiama cinema.gd, da cui prende cielo, scia e obiettivo.

## Il fuoco addosso alla stazione: crepe incandescenti che si allargano, focolai, e il chiarore delle esplosioni sulle sue pareti.
const FUOCO := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform sampler2D disegno : filter_nearest, repeat_disable;
uniform vec4 pezzo = vec4(0.0, 0.0, 101.0, 96.0);
uniform vec2 foglio = vec2(1024.0);
uniform float t = 0.0;
uniform float brucia = 0.0;
uniform vec4 lampi[6];
varying vec2 at;
void vertex() { at = VERTEX; }
""" + "%COMUNE%" + """
void fragment() {
	vec2 p = floor(at) + 0.5;
	vec4 b = texture(disegno, (p + pezzo.xy) / foglio);
	if (b.a < 0.5 || p.x < 0.0 || p.y < 0.0 || p.x > pezzo.z || p.y > pezzo.w) { discard; }
	float scuro = 1.0 - dot(b.rgb, vec3(0.3, 0.6, 0.1));
	vec2 m = p - pezzo.zw * 0.5;
	// Le crepe corrono fra un pannello e l'altro, dove il disegno e' scuro.
	float n = nube(p * 0.085 + 3.0), v = 1.0 - abs(nube(p * 0.13 + n * 1.6) * 2.0 - 1.0);
	float crepa = smoothstep(1.0 - 0.16 * brucia, 1.0, v) * smoothstep(0.25, 0.75, scuro) * smoothstep(0.0, 0.25, brucia);
	float batte = 0.70 + 0.30 * sin(t * 9.0 + n * 30.0) * sin(t * 5.3 + p.x * 0.3);
	vec3 c = mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.72, 0.28), crepa) * crepa * batte * 1.15;
	// I focolai: tre punti che ardono, con la fiamma che trema.
	for (int i = 0; i < 4; i++) {
		vec2 dove = vec2(caso(vec2(float(i) + 2.0, 7.0)) - 0.5, caso(vec2(float(i) + 5.0, 3.0)) - 0.5) * pezzo.zw * 0.62;
		float parte = smoothstep(float(i) * 0.16, float(i) * 0.16 + 0.30, brucia);
		float q = length(m - dove) / (5.0 + 7.0 * parte);
		float fiamma = onda(p * 0.45 + vec2(t * 1.3, t * 7.0 + float(i) * 9.0));
		c += mix(vec3(0.90, 0.20, 0.03), vec3(1.0, 0.86, 0.45), clamp(1.4 - q * 1.6, 0.0, 1.0)) * exp(-q * q * 1.7) * parte * (0.35 + 0.85 * fiamma);
	}
	vec3 l = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (lampi[i].z <= 0.0) { continue; }
		float q = length(p - lampi[i].xy) / lampi[i].w;
		l += (vec3(1.0, 0.62, 0.26) * exp(-q * q) + vec3(0.55, 0.16, 0.05) * exp(-q * 1.2)) * lampi[i].z * (0.25 + 0.9 * dot(b.rgb, vec3(0.33)));
	}
	// Tante insieme non diventano una macchia: la luce si satura, e il disegno sotto si legge ancora.
	c += (vec3(1.0) - exp(-l * 0.85)) * vec3(0.80, 0.62, 0.42);
	COLOR = vec4(gradini(c, p, 18.0), 1.0);
}
"""
## La luce che la grande esplosione getta tutt'intorno, gli anelli dell'onda d'urto e il fumo rovente che resta.
const VAMPA := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec2 centro = vec2(128.0, 112.0);
uniform float t = 0.0;
uniform float eta = -1.0;
uniform vec4 lampi[6];
varying vec2 at;
void vertex() { at = VERTEX; }
""" + "%COMUNE%" + """
void fragment() {
	vec2 p = floor(at) + 0.5, d = p - centro;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (lampi[i].z <= 0.0) { continue; }
		float q = length(p - lampi[i].xy) / lampi[i].w;
		c += (vec3(1.0, 0.70, 0.36) * exp(-q * q * 2.2) * 0.75 + vec3(0.75, 0.20, 0.06) * exp(-q * 1.5) * 0.30) * lampi[i].z;
	}
	if (eta >= 0.0) {
		float r = length(d);
		// Il cuore: bianco, poi arancio, poi una brace.
		float cuore = exp(-eta * 2.3), largo = 26.0 + 150.0 * (1.0 - exp(-eta * 2.2));
		c += vec3(1.0, 0.94, 0.80) * exp(-r * r / (largo * largo * 0.18)) * exp(-eta * 3.4) * 1.6;
		c += vec3(1.0, 0.50, 0.16) * exp(-r * r / (largo * largo * 0.55)) * cuore * 0.75;
		c += vec3(0.45, 0.10, 0.09) * exp(-r / (largo * 0.9)) * exp(-eta * 0.9) * 0.6;
		// I raggi, che si spengono subito.
		float a = atan(d.y, d.x), raggi = pow(onda(vec2(a * 4.2 + 20.0, 1.0)), 3.0) + pow(onda(vec2(a * 9.0 + 40.0, 5.0)), 4.0);
		c += vec3(1.0, 0.72, 0.40) * raggi * exp(-r / (60.0 + eta * 260.0)) * exp(-eta * 4.2) * 1.3;
		// L'onda d'urto: un anello sottile visto di taglio, inclinato, e uno tondo piu' debole.
		vec2 e = vec2(d.x * 0.94 + d.y * 0.34, (d.y * 0.94 - d.x * 0.34) * 3.6);
		float re = length(e), corre = 250.0 * (1.0 - exp(-eta * 1.25)), grana = 0.55 + 0.45 * onda(vec2(atan(e.y, e.x) * 14.0, eta * 5.0));
		float filo = exp(-pow((re - corre) / (2.2 + eta * 5.0), 2.0));
		c += mix(vec3(0.55, 0.75, 1.0), vec3(1.0, 0.62, 0.34), smoothstep(0.0, 1.2, eta)) * filo * grana * exp(-eta * 1.15) * 1.25;
		c += vec3(0.60, 0.34, 0.40) * exp(-pow((r - corre * 0.62) / (4.0 + eta * 9.0), 2.0)) * exp(-eta * 2.0) * 0.45;
		// Quel che resta: gas rovente che si allarga e si raffredda.
		float passo = 1.0 + eta * 0.55, gas = nube(d / (17.0 * passo) + vec2(eta * 0.12, 4.0)) * nube(d / (8.0 * passo) + 9.0);
		float campo = exp(-pow(r / (34.0 + eta * 26.0), 2.0) * 1.3) * smoothstep(0.05, 0.6, eta);
		c += mix(vec3(0.95, 0.34, 0.08), vec3(0.30, 0.09, 0.20), smoothstep(0.3, 2.4, eta)) * smoothstep(0.16, 0.50, gas) * campo * exp(-eta * 0.42) * 1.15;
	}
	COLOR = vec4(gradini(max(c, vec3(0.0)), p, 24.0), 1.0);
}
"""
## La grande esplosione del gioco e' un ovale di un colore solo: qui prende un cuore, un bordo morbido e una grana.
const OVALE := """shader_type canvas_item;
render_mode unshaded, blend_add;
varying vec2 at;
varying vec4 tinta;
void vertex() { at = VERTEX; tinta = COLOR; }
""" + "%COMUNE%" + """
void fragment() {
	float r = length(at * vec2(1.0, 1.3333));
	float dentro = pow(max(1.0 - r, 0.0), 0.75);
	float orlo = exp(-pow((r - 0.93) / 0.05, 2.0)) * 0.55;
	vec2 p = floor(FRAGCOORD.xy / 3.0);
	COLOR = vec4(gradini(tinta.rgb * (dentro * 0.95 + orlo), p, 20.0), 1.0);
}
"""
## Il chiarore dell'esplosione sull'astronave che scappa, sul lato da cui viene.
const RIFLESSO := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform sampler2D disegno : filter_nearest, repeat_disable;
uniform vec4 pezzo = vec4(0.0, 0.0, 112.0, 46.0);
uniform vec2 foglio = vec2(1024.0);
uniform vec2 verso = vec2(0.0, 1.0);
uniform float quanto = 0.0;
uniform vec3 colore = vec3(1.0, 0.52, 0.20);
varying vec2 at;
void vertex() { at = VERTEX; }
float c_e(vec2 p) { return p.x < 0.0 || p.y < 0.0 || p.x > pezzo.z || p.y > pezzo.w ? 0.0 : step(0.5, texture(disegno, (p + pezzo.xy) / foglio).a); }
void fragment() {
	vec2 p = floor(at) + 0.5;
	if (c_e(p) < 0.5) { discard; }
	vec3 b = texture(disegno, (p + pezzo.xy) / foglio).rgb;
	float orlo = 0.0;
	for (int i = 1; i <= 5; i++) { orlo = max(orlo, (1.0 - c_e(p + verso * float(i))) * (1.0 - float(i - 1) * 0.19)); }
	COLOR = vec4(colore * (0.10 + dot(b, vec3(0.33)) * 0.55 + orlo * 0.9 * step(0.02, dot(b, vec3(1.0)))) * quanto, 1.0);
}
"""

var cinema: Node = null
var s := {}
var cerca := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 901
	process_physics_priority = 100001


func _codice(c: String) -> String:
	return c.replace("%COMUNE%", cinema.COMUNE)


func _physics_process(_delta: float) -> void:
	if s.is_empty() or not is_instance_valid(s.pavimento):
		return
	s.era = s.get("sta", s.pavimento.transform)
	s.sta = s.pavimento.transform
	# Un taglio, non un movimento.
	if s.era.get_scale().x > s.sta.get_scale().x * 1.6 or s.sta.get_scale().x > s.era.get_scale().x * 1.6:
		s.era = s.sta


func _process(delta: float) -> void:
	if not s.is_empty() and (not is_instance_valid(s.quadro) or not is_instance_valid(s.pavimento)):
		for chi in ["nave", "davanti"]:
			if s.has(chi) and is_instance_valid(s[chi]):
				s[chi].queue_free()
		s = {}
	if s.is_empty():
		cerca -= 1
		if cerca > 0:
			return
		cerca = 3
		var gioco := get_tree().root.get_node_or_null("GameLoop/Picture")
		if gioco == null:
			return
		for modo in gioco.get_children():
			if modo.has_node("Flight/Gunship") and modo.has_node("Flight/Sprites"):
				_monta(modo.get_node("Flight"), modo.get_node("Flight/Gunship"), true)
			elif modo.has_node("Picture/Zebes") and modo.has_node("Picture/Floor") and modo.has_node("Picture/Sprites/vortex"):
				_monta(modo.get_node("Picture"), modo.get_node("Picture/Floor"), false)
		return
	s.t += delta
	if s.arrivo:
		_arrivo(delta)
	else:
		_fuga(delta)
	if not s.is_empty():
		_pezzi(delta)
		s.disegna.queue_redraw()


func _strato(nome: String, codice: String, dove: Rect2) -> Polygon2D:
	return cinema._strato(nome, codice, dove)


func _monta(quadro: Node, pavimento: Node2D, arrivo: bool) -> void:
	var tutto := Rect2(-300, -60, 856, 344)
	s = {quadro = quadro, pavimento = pavimento, arrivo = arrivo, t = 0.0, eta = -1.0, lampi = [], pezzi = [], passi = [], visti = {}, brucia = 0.0, scossa = 0.0, dietro = false, forte = 0.0}
	s.sprites = quadro.get_node("Sprites")
	s.cielo = _strato("ColoniaCielo", cinema.CIELO, tutto)
	quadro.add_child(s.cielo)
	# Il cielo sta dietro a tutto, ma sopra al fondo nero.
	quadro.move_child(s.cielo, quadro.get_node("Backdrop").get_index() + 1)
	s.vampa = _strato("ColoniaVampa", _codice(VAMPA), tutto)
	quadro.add_child(s.vampa)
	s.scia = _strato("ColoniaScia", cinema.SCIA, tutto)
	quadro.add_child(s.scia)
	s.disegna = Node2D.new()
	s.disegna.name = "ColoniaPezzi"
	s.disegna.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.disegna.draw.connect(_disegna)
	quadro.add_child(s.disegna)
	s.obiettivo = _strato("ColoniaObiettivo", cinema.OBIETTIVO, tutto)
	quadro.add_child(s.obiettivo)
	s.caso = RandomNumberGenerator.new()
	s.caso.seed = 1994
	for i in 6:
		s.lampi.append(Vector4.ZERO)
	var ovale := quadro.get_node_or_null("Blast") as Polygon2D
	if ovale != null:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = _codice(OVALE)
		ovale.material = m
		s.ovale = ovale


## Il disegno che il gioco mostra in quel punto, tutto suo: per accendergli addosso il fuoco.
func _addosso(nome: String, codice: String, a: Node2D, disegno: Texture2D, pezzo: Rect2, da: Vector2) -> Polygon2D:
	var p := _strato(nome, _codice(codice), Rect2(Vector2.ZERO, pezzo.size))
	p.material.set_shader_parameter("disegno", disegno)
	p.material.set_shader_parameter("foglio", disegno.get_size())
	p.material.set_shader_parameter("pezzo", Vector4(pezzo.position.x, pezzo.position.y, pezzo.size.x, pezzo.size.y))
	p.position = da
	a.add_child(p)
	return p


## La nave col suo peso e i suoi motori (nave.gd); da_dietro: se la vediamo allontanarsi.
func _nave(da_dietro: bool) -> Node:
	if not s.has("nave"):
		s.nave = load("res://nave.gd").new()
		add_child(s.nave)
		s.nave.prepara(cinema, s.quadro, s.pavimento, da_dietro)
	return s.nave


func _posto() -> Transform2D:
	var qui: Transform2D = s.pavimento.transform
	if get_tree().physics_interpolation and s.has("era"):
		qui = s.era.interpolate_with(s.sta, Engine.get_physics_interpolation_fraction())
	return qui


func _lampo(dove: Vector2, forza: float, largo: float) -> void:
	var peggio := 0
	for i in 6:
		if s.lampi[i].z < s.lampi[peggio].z:
			peggio = i
	s.lampi[peggio] = Vector4(dove.x, dove.y, forza, largo)


func _spegni(delta: float) -> void:
	for i in 6:
		var l: Vector4 = s.lampi[i]
		l.z = maxf(l.z - delta * (2.2 + l.z * 2.0), 0.0)
		s.lampi[i] = l


## Schegge e scintille: dove, velocita', vita, grandezza, quanto ruotano, e se sono un pezzo vero della stazione.
func _scheggia(dove: Vector2, vel: Vector2, vita: float, tipo: int, grande: float) -> void:
	if s.pezzi.size() < 420:
		s.pezzi.append([dove, vel, 0.0, vita, tipo, grande, s.caso.randf() * TAU, s.caso.randf_range(-5.0, 5.0), s.caso.randf()])


func _scoppio(dove: Vector2, quante: int, forza: float) -> void:
	for i in quante:
		var v: Vector2 = Vector2.from_angle(s.caso.randf() * TAU) * (6.0 + s.caso.randf() * s.caso.randf() * forza)
		_scheggia(dove, v, 0.35 + s.caso.randf() * 1.1, 0 if s.caso.randf() < 0.75 else 1, 1.0)


func _pezzi(delta: float) -> void:
	var restano := []
	for p in s.pezzi:
		p[2] += delta
		if p[2] >= p[3]:
			continue
		p[0] += p[1] * delta
		p[6] += p[7] * delta
		restano.append(p)
	s.pezzi = restano


func _disegna() -> void:
	if s.is_empty():
		return
	var d: Node2D = s.disegna
	for p in s.pezzi:
		var v: float = p[2] / p[3]
		var dove: Vector2 = p[0].floor()
		var caldo := Color(1.0, 0.95, 0.75).lerp(Color(1.0, 0.45, 0.10), minf(v * 2.2, 1.0)).lerp(Color(0.25, 0.05, 0.08), maxf(v * 2.0 - 1.0, 0.0))
		caldo.a = 1.0 if v < 0.72 else (1.0 - v) / 0.28
		match int(p[4]):
			0: # una scintilla, lunga quanto corre
				var coda: Vector2 = -p[1].normalized()
				var lunga := int(clampf(p[1].length() * 0.035, 0.0, 6.0))
				for i in lunga + 1:
					var c := caldo
					c.a *= 1.0 - float(i) / float(lunga + 1)
					d.draw_rect(Rect2((dove + coda * float(i)).floor(), Vector2.ONE), c)
			1: # un frammento scuro col bordo rovente
				d.draw_rect(Rect2(dove, Vector2(2, 2)), Color(0.17, 0.13, 0.22, caldo.a))
				d.draw_rect(Rect2(dove, Vector2.ONE), caldo)
			2: # un pannello della stazione, preso dal suo disegno, che gira su se stesso
				if s.get("foglio") != null:
					var g: float = p[5] * (1.0 + v * 1.3)
					var lato := absf(cos(p[6])) * 0.85 + 0.15
					var q := Vector2(9.0 * g * lato, 8.0 * g)
					var da := Rect2(14.0 + floorf(p[8] * 6.0) * 11.0, 16.0 + floorf(fposmod(p[8] * 37.0, 1.0) * 6.0) * 10.0, 9, 8)
					var luce := clampf(1.25 - v * 1.1, 0.16, 1.0)
					# Strappato, non tagliato: ogni lamiera ha gli angoli che le sono rimasti.
					var forma := PackedVector2Array()
					var uv := PackedVector2Array()
					var gira: float = p[6] * 0.5
					for i in 6:
						var a := TAU * float(i) / 6.0
						var storto: float = 0.52 + 0.48 * fposmod(sin(p[8] * 91.0 + float(i) * 47.0) * 917.0, 1.0)
						var punto := Vector2(cos(a), sin(a)) * 0.56 * storto
						forma.append((p[0] + (punto * q).rotated(gira) * 1.5).round())
						uv.append((da.get_center() + punto * da.size) / s.foglio.get_size())
					if Geometry2D.triangulate_polygon(forma).size() > 0:
						d.draw_colored_polygon(forma, Color(luce, luce * 0.80, luce * 0.72, caldo.a), uv, s.foglio)


func _cielo(meta: Vector2, forte: float) -> void:
	var m: ShaderMaterial = s.cielo.material
	m.set_shader_parameter("t", s.t + 40.0)
	m.set_shader_parameter("forte", forte)
	m.set_shader_parameter("pianeta", meta)
	s.obiettivo.material.set_shader_parameter("forte", forte)


## La scia dei motori, da dove passa l'astronave.
func _motori(punto: Vector2, scala: float, accesi: bool, luce := 1.0, vita := 1.5) -> void:
	if accesi:
		s.passi.push_front([punto, scala, s.t])
	while s.passi.size() > 0 and s.t - s.passi[-1][2] > vita:
		s.passi.pop_back()
	var punti := PackedVector4Array()
	for i in 20:
		var j := int(round(float(i) / 19.0 * float(s.passi.size() - 1))) if s.passi.size() > 1 else -1
		# Dove vola la nave nuova, le scie sono le sue.
		if j < 0 or s.has("nave"):
			punti.append(Vector4.ZERO)
			continue
		var q: Array = s.passi[j]
		punti.append(Vector4(q[0].x, q[0].y, clampf(q[1] * 8.0, 0.7, 30.0), pow(1.0 - (s.t - q[2]) / vita, 1.6) * clampf(1.2 - q[1] * 0.12, 0.0, 1.0) * luce))
	var m: ShaderMaterial = s.scia.material
	m.set_shader_parameter("passi", punti)
	m.set_shader_parameter("t", s.t)
	m.set_shader_parameter("motore", Vector4(punto.x, punto.y, clampf(scala * 15.0, 1.4, 110.0), clampf(1.15 - scala * 0.06, 0.35, 1.0) * luce) if accesi else Vector4.ZERO)


func _luci() -> void:
	var l := PackedVector4Array(s.lampi)
	var m: ShaderMaterial = s.vampa.material
	m.set_shader_parameter("lampi", l)
	m.set_shader_parameter("t", s.t)
	m.set_shader_parameter("eta", s.eta)


# ---------------------------------------------------------------- l'arrivo

func _arrivo(delta: float) -> void:
	var quadro: Node = s.quadro
	var nave: Node2D = s.pavimento
	var stazione := s.sprites.get_node_or_null("station_under_attack") as Node2D
	if stazione == null:
		# Di fronte, fra le stelle che corrono.
		s.forte = minf(s.forte + delta / 0.5, 1.0)
		_cielo(Vector2(128, 96), s.forte * 0.8)
		_motori(Vector2.ZERO, 0.0, false)
		if nave.visible:
			if not s.has("davanti"):
				s.davanti = load("res://nave.gd").new()
				add_child(s.davanti)
				s.davanti.prepara(cinema, quadro, nave, false)
				s.davanti.tira = 3.2
			# La spinta le esce da sotto, e resta indietro mentre ci passa accanto.
			s.davanti.fuga = _posto() * Vector2(56.0, 105.0)
			s.davanti.passo(delta, _posto().get_scale().x < 5.0, 1.6, 0.30)
			s.davanti.ordina()
		quadro.move_child(s.obiettivo, -1)
		return
	if s.has("davanti"):
		if is_instance_valid(s.davanti):
			s.davanti.smonta()
		s.erase("davanti")
	if not s.dietro:
		s.dietro = true
		s.t = 0.0
		s.passi.clear()
	var centro := stazione.position + Vector2(-2, -1)
	# Il suo disegno arriva qualche fotogramma dopo.
	if not s.has("fuoco"):
		var disegno: Texture2D = cinema._disegno(stazione.get_node_or_null("Visual"))
		if disegno != null:
			var misura := disegno.get_size()
			s.foglio = disegno
			var visto := stazione.get_node("Visual") as Node2D
			var da: Vector2 = Vector2(visto.get("PictureOffset")) + Vector2(visto.get("_stepOffset")) + visto.position
			s.fuoco = _addosso("ColoniaFuoco", FUOCO, stazione, disegno, Rect2(Vector2.ZERO, misura), da)
			s.meta = da + misura * 0.5
	if s.has("meta"):
		centro = stazione.position + s.meta
	_cielo(centro + Vector2(0, -10), 1.0)
	# E' gia' sotto attacco: brucia, e ogni tanto qualcosa salta.
	s.brucia = minf(0.34 + s.t * 0.030, 0.62)
	_spegni(delta)
	if s.t > s.get("prossimo", 0.7):
		s.prossimo = s.t + s.caso.randf_range(0.45, 1.25)
		var dove := centro + Vector2(s.caso.randf_range(-32, 32), s.caso.randf_range(-30, 30))
		_lampo(dove, s.caso.randf_range(0.7, 1.2), s.caso.randf_range(9.0, 17.0))
		_scoppio(dove, s.caso.randi_range(5, 11), 34.0)
	if s.has("fuoco"):
		var m: ShaderMaterial = s.fuoco.material
		var qui := PackedVector4Array()
		for l in s.lampi:
			var q: Vector2 = Vector2(l.x, l.y) - stazione.position - s.fuoco.position
			qui.append(Vector4(q.x, q.y, l.z, l.w * 1.7))
		m.set_shader_parameter("lampi", qui)
		m.set_shader_parameter("t", s.t)
		m.set_shader_parameter("brucia", s.brucia)
	_luci()
	var lontana := _posto().get_scale().x
	# Corre verso la stazione, poi frena: i motori lo raccontano.
	var posto: Transform2D = _nave(true).passo(delta, nave.visible, 1.35 - 0.65 * smoothstep(3.5, 6.5, s.t), 0.30)
	_motori(posto * Vector2(56.0, 31.0), lontana * 0.8, nave.visible, 0.62)
	_polvere_dietro()
	for nome in ["scia", "disegna", "obiettivo"]:
		quadro.move_child(s[nome], -1)
	s.nave.ordina()
	# Il nome della colonia resta davanti a tutto.
	for nome in ["Caption", "CaptionSecond"]:
		if quadro.has_node(nome):
			quadro.move_child(quadro.get_node(nome), -1)


## Grani che ci passano accanto finche' l'astronave corre verso la stazione.
func _polvere_dietro() -> void:
	if not s.has("polvere"):
		s.polvere = Node2D.new()
		s.polvere.name = "ColoniaPolvere"
		s.polvere.material = CanvasItemMaterial.new()
		s.polvere.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.polvere.draw.connect(_disegna_polvere)
		s.quadro.add_child(s.polvere)
	s.polvere.queue_redraw()


func _disegna_polvere() -> void:
	if s.is_empty() or not s.has("polvere"):
		return
	var corre: float = s.t
	var spinta := (1.0 - smoothstep(3.6, 6.2, corre)) * smoothstep(0.0, 0.3, corre)
	if not s.arrivo:
		corre = maxf(s.eta, 0.0)
		spinta = smoothstep(0.05, 0.3, corre) * (1.0 - smoothstep(0.7, 1.5, corre))
	if spinta <= 0.0:
		return
	var centro: Vector2 = s.get("fuga", Vector2(124, 150))
	for i in 46:
		var a := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var b := fposmod(sin(float(i) * 78.233) * 12543.123, 1.0)
		var k := fposmod(b + corre * (0.22 + a * 0.30), 1.0)
		var verso := Vector2.from_angle(a * TAU * 7.0)
		var dove := (centro + verso * (54.0 + k * k * 270.0)).floor()
		var lungo := int(1.0 + k * k * 9.0)
		for j in lungo:
			s.polvere.draw_rect(Rect2((dove - verso * float(j)).floor(), Vector2.ONE), Color(0.66, 0.72, 1.0) * (spinta * k * 0.9 * (1.0 - float(j) / float(lungo))))


# ---------------------------------------------------------------- la fuga

func _fuga(delta: float) -> void:
	var quadro: Node = s.quadro
	# Sotto il nero la scena cambia: da qui in poi c'e' Zebes, e ci pensa cinema.gd.
	if not s.sprites.has_node("vortex"):
		if s.has("nave") and is_instance_valid(s.nave):
			s.nave.smonta()
		for nome in ["cielo", "vampa", "scia", "disegna", "obiettivo", "fuoco", "riflesso", "polvere"]:
			if s.has(nome) and is_instance_valid(s[nome]):
				s[nome].queue_free()
		quadro.offset = quadro.get_meta("fermo", quadro.offset)
		quadro.move_child(s.pavimento, s.sprites.get_index())
		s = {}
		# Che non ci torni sopra: il vortice non c'e' piu'.
		return
	var piano: Node2D = s.pavimento
	var posto := _posto()
	s.forte = minf(s.forte + delta / 0.8, 1.0)
	var centro := posto * Vector2(50.0, 48.0)
	if s.eta < 0.0:
		s.centro = centro
		if not s.has("fuoco"):
			var foglio: Texture2D = cinema._disegno(piano)
			if foglio != null:
				var ritaglio: Image = foglio.get_image().get_region(Rect2i(0, 0, 101, 96))
				s.foglio = ImageTexture.create_from_image(ritaglio)
				s.fuoco = _addosso("ColoniaFuoco", FUOCO, piano, s.foglio, Rect2(0, 0, 101, 96), Vector2.ZERO)
	_cielo(s.centro, s.forte)
	_spegni(delta)
	# Ogni esplosione del gioco che si accende getta luce e schegge.
	for n in s.sprites.get_children():
		var visto: Node = n.get_node_or_null("Visual")
		var mostra := String(visto.get("Picture")) if visto != null else ""
		var acceso := mostra.contains("explosion") or mostra.contains("blast")
		if acceso and not s.visti.has(n):
			s.visti[n] = s.t
			var grossa := mostra.contains("large")
			_lampo(n.position, 1.5 if grossa else 1.05, 26.0 if grossa else 17.0)
			_scoppio(n.position, 20 if grossa else 11, 95.0 if grossa else 58.0)
			s.scossa = maxf(s.scossa, 0.55 if grossa else 0.22)
		elif acceso and s.t - s.visti[n] > 0.62:
			s.visti[n] = s.t
			_lampo(n.position, 0.8, 15.0)
			_scoppio(n.position, 5, 44.0)
	if s.eta < 0.0:
		s.brucia = clampf((s.t - 1.2) / 5.2, 0.0, 1.0)
		if s.has("fuoco"):
			var m: ShaderMaterial = s.fuoco.material
			var indietro := posto.affine_inverse()
			var qui := PackedVector4Array()
			for l in s.lampi:
				var q: Vector2 = indietro * Vector2(l.x, l.y)
				qui.append(Vector4(q.x, q.y, l.z, l.w * 1.6 / maxf(posto.get_scale().x, 0.05)))
			m.set_shader_parameter("lampi", qui)
			m.set_shader_parameter("t", s.t)
			m.set_shader_parameter("brucia", s.brucia)
		if s.has("ovale") and s.ovale.visible:
			_esplode()
	else:
		s.eta += delta
		_scappa(delta, posto)
	s.vampa.material.set_shader_parameter("centro", s.centro)
	_luci()
	s.scossa = maxf(s.scossa - delta * 1.1, 0.0)
	var f: float = s.scossa * s.scossa * 4.5
	quadro.offset = quadro.get_meta("fermo", quadro.offset)
	quadro.set_meta("fermo", quadro.offset)
	if f > 0.05:
		quadro.offset += Vector2(roundf(sin(s.t * 71.0) * f), roundf(sin(s.t * 93.0 + 1.0) * f)) * float(quadro.scale.x if "scale" in quadro else 1.0)
	for nome in ["vampa", "disegna", "obiettivo"]:
		quadro.move_child(s[nome], -1)
	# Scappando ci viene addosso: passa davanti agli asteroidi, e la scia le resta dietro.
	if s.eta >= 0.0 and posto.get_scale().x > 0.8 and piano.get_index() < s.sprites.get_index():
		quadro.move_child(piano, s.sprites.get_index())
	if s.scia.get_index() > piano.get_index():
		quadro.move_child(s.scia, piano.get_index())


## La stazione se ne va: l'onda d'urto, i suoi pannelli che volano via girando, e una pioggia di schegge roventi.
func _esplode() -> void:
	s.eta = 0.0
	s.scossa = 1.0
	s.fuga = s.centro
	if s.has("fuoco") and is_instance_valid(s.fuoco):
		s.fuoco.queue_free()
		s.erase("fuoco")
	for i in 34:
		var a: float = s.caso.randf() * TAU
		_scheggia(s.centro + Vector2.from_angle(a) * s.caso.randf() * 14.0, Vector2.from_angle(a) * s.caso.randf_range(14.0, 105.0), s.caso.randf_range(2.2, 5.2), 2, s.caso.randf_range(0.35, 0.95))
	for i in 190:
		var a: float = s.caso.randf() * TAU
		var v: float = 12.0 + s.caso.randf() * s.caso.randf() * 230.0
		_scheggia(s.centro, Vector2.from_angle(a) * v, s.caso.randf_range(0.7, 4.4), 0 if s.caso.randf() < 0.7 else 1, 1.0)


## L'astronave esce dalla vampa e ci passa accanto, con il fuoco alle spalle.
func _scappa(delta: float, posto: Transform2D) -> void:
	var piano: Node2D = s.pavimento
	var scala := posto.get_scale().x
	var punto := posto * Vector2(56.0, 30.0)
	var c_e: bool = piano.visible and scala < 60.0
	if c_e:
		if not s.has("nave"):
			# L'onda d'urto la prende di spalle.
			_nave(false).urto(Vector2(0.7, -1.0), 1.1)
			s.nave.colore = 0.35
		s.nave.colore = maxf(s.nave.colore - delta * 0.12, 0.0)
		s.nave.fuga = s.centro
		posto = s.nave.passo(delta, scala < 5.0, 1.7, 1.35 * exp(-s.eta * 0.55) + 0.25)
		punto = posto * Vector2(56.0, 30.0)
		s.nave.ordina()
	elif s.has("nave"):
		s.nave.resta(delta)
	_motori(punto, scala * 0.45, c_e and scala < 5.0, 0.55, 1.0)
	_polvere_dietro()
	if c_e and not s.has("riflesso"):
		var foglio: Texture2D = cinema._disegno(piano)
		if foglio != null:
			var ritaglio := ImageTexture.create_from_image(foglio.get_image().get_region(Rect2i(0, 0, 112, 46)))
			s.riflesso = _addosso("ColoniaRiflesso", RIFLESSO, piano, ritaglio, Rect2(0, 0, 112, 46), Vector2.ZERO)
	if s.has("riflesso") and is_instance_valid(s.riflesso):
		var verso: Vector2 = posto.affine_inverse().basis_xform(s.centro - punto)
		s.riflesso.material.set_shader_parameter("verso", verso.normalized() if verso.length() > 0.01 else Vector2.DOWN)
		s.riflesso.material.set_shader_parameter("quanto", clampf(1.25 * exp(-s.eta * 1.0), 0.0, 1.0))
