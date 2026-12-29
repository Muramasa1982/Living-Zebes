extends Node
## L'astronave di Samus quando vola: ha un peso, si piega nelle virate, galleggia sui suoi motori e trema quando spingono.
## Porta con se' quel che si vede quando atterra: gli anelli del campo, l'aria che si piega, gli sbuffi, il lampo sul visore.
## Si sposta solo il disegno: dov'e' la nave per il gioco, e quando arriva, non cambia. La usano cinema.gd, colonia.gd e finale.gd.

const PERNO := Vector2(56.0, 26.0)
## Le bocche dei motori nel suo disegno: le due gondole e quello grande in mezzo.
const BOCCHE := [Vector2(36.0, 15.0), Vector2(75.0, 15.0), Vector2(56.0, 31.0)]
const PASSI := 16
const ANELLI := 9

const SCIE := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 passi[48];
uniform vec4 anelli[9];
uniform vec4 giri[9];
uniform float t = 0.0;
uniform vec3 fredda = vec3(0.20, 0.34, 1.00);
uniform vec3 viva = vec3(0.66, 0.90, 1.00);
varying vec2 at;
void vertex() { at = VERTEX; }
%COMUNE%
void fragment() {
	vec2 p = (floor(at * 2.0) + 0.5) * 0.5;
	vec3 c = vec3(0.0);
	for (int m = 0; m < 3; m++) {
		float scia = 0.0, anima = 0.0, nodi = 0.0;
		for (int i = 0; i < 15; i++) {
			vec4 a = passi[m * 16 + i], b = passi[m * 16 + i + 1];
			if (a.w <= 0.0 || b.z <= 0.0) { break; }
			vec2 ab = b.xy - a.xy;
			float k = clamp(dot(p - a.xy, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0), e = mix(a.w, b.w, k), largo = max(mix(a.z, b.z, k), 0.45);
			vec2 via = p - a.xy - ab * k;
			// La fiamma non e' un tubo: si sfrangia mentre invecchia.
			float vecchia = (float(i) + k) / 15.0;
			float mosso = onda(p * (1.6 / largo) + vec2(t * 7.0, float(m) * 9.0)) - 0.5;
			float q = length(via) / largo * max(1.0 + mosso * (0.5 + 1.2 * vecchia), 0.45);
			scia = max(scia, exp(-q * q * 0.9) * e);
			anima = max(anima, exp(-q * q * 9.0) * e);
			nodi = max(nodi, exp(-q * q * 4.0) * e * (1.0 - vecchia) * pow(0.5 + 0.5 * cos((float(i) + k) * 4.4 - t * 26.0), 3.0));
		}
		c += fredda * scia * 0.62 + viva * (anima * 0.85 + nodi * 0.55);
	}
	// Gli anelli del campo, gli stessi dell'atterraggio, che restano indietro e si allargano.
	for (int i = 0; i < 9; i++) {
		if (anelli[i].w <= 0.0) { continue; }
		vec2 d = p - anelli[i].xy;
		d = vec2(d.x * giri[i].x + d.y * giri[i].y, d.y * giri[i].x - d.x * giri[i].y) * vec2(1.0, giri[i].z);
		float r = length(d) / anelli[i].z, spesso = max(0.075, 0.55 / anelli[i].z);
		float rotto = 0.55 + 0.45 * step(0.22, caso(vec2(floor(atan(d.y, d.x) * 7.0), floor(t * 12.0) + float(i))));
		c += mix(vec3(0.25, 0.60, 1.0), viva, 0.5) * exp(-pow((r - 1.0) / spesso, 2.0)) * rotto * anelli[i].w * (d.y < 0.0 ? 0.5 : 1.0);
	}
	COLOR = vec4(gradini(c, p * 2.0, 24.0), 1.0);
}
"""
## L'aria dietro ai motori, che piega quel che si vede attraverso.
const PIEGA := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 passi[48];
uniform float t = 0.0;
uniform float forza = 1.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = (floor(at * 2.0) + 0.5) * 0.5;
	float qui = 0.0;
	for (int m = 0; m < 3; m++) { for (int i = 0; i < 8; i++) {
		vec4 a = passi[m * 16 + i];
		if (a.w <= 0.0) { continue; }
		float q = length(p - a.xy) / (a.z * 3.4 + 2.0);
		qui = max(qui, exp(-q * q) * a.w);
	} }
	if (qui < 0.05) { discard; }
	vec2 v = vec2(sin(p.y * 0.62 - t * 9.0) + 0.55 * sin(p.y * 0.27 + p.x * 0.19 - t * 5.3), sin(p.x * 0.41 + t * 7.0) * 0.7) * qui * forza * 1.7;
	v = floor(v * 2.0 + 0.5) * 0.5;
	vec2 uno = vec2(dFdx(SCREEN_UV.x) / max(dFdx(at.x), 0.0001), dFdy(SCREEN_UV.y) / dFdy(at.y));
	COLOR = vec4(texture(schermo, SCREEN_UV + v * uno).rgb * (1.0 + 0.10 * qui), 1.0);
}
"""
## Addosso alla nave: i motori che la illuminano, il metallo che prende luce quando si inclina, il lampo che corre sul visore.
const ADDOSSO := """shader_type canvas_item;
render_mode unshaded, blend_add;
uniform sampler2D disegno : filter_nearest, repeat_disable;
uniform vec2 foglio = vec2(1024.0);
uniform float t = 0.0;
uniform float spinta = 1.0;
uniform float piega = 0.0;
uniform float dietro = 0.0;
uniform float forte = 1.0;
uniform vec3 viva = vec3(0.66, 0.90, 1.00);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = floor(at) + 0.5;
	vec4 b = texture(disegno, p / foglio);
	if (b.a < 0.5 || p.x < 0.0 || p.y < 0.0 || p.x > 112.0 || p.y > 46.0) { discard; }
	vec3 c = vec3(0.0);
	float chiaro = dot(b.rgb, vec3(0.33));
	float batte = 0.82 + 0.18 * sin(t * 41.0) * sin(t * 27.0 + 1.0);
	if (dietro > 0.5) {
		// Vista da dietro: le bocche bianche ardono, e tingono le gondole.
		float bocca = step(0.93, min(b.r, min(b.g, b.b)));
		c += viva * bocca * 0.5 * spinta * batte;
		for (int i = 0; i < 3; i++) {
			vec2 m = i == 0 ? vec2(36.0, 15.0) : (i == 1 ? vec2(73.0, 15.0) : vec2(54.0, 30.0));
			float q = length((p - m) * vec2(1.0, i == 2 ? 1.6 : 1.0)) / (i == 2 ? 15.0 : 11.0);
			c += viva * vec3(0.6, 0.8, 1.0) * exp(-q * q * 1.3) * (0.12 + chiaro * 0.75) * spinta * batte * 0.75;
		}
	} else {
		// Vista davanti: il chiarore dei motori le sale da sotto.
		float sotto = smoothstep(26.0, 45.0, p.y);
		c += viva * vec3(0.45, 0.70, 1.0) * sotto * (0.05 + chiaro * 0.9) * spinta * batte * 0.65;
		float lampo = mod(t * 34.0, 210.0) - 20.0, l = abs(p.x + p.y * 0.8 - lampo);
		float visore = step(0.35, b.g) * step(b.r, 0.14);
		c += vec3(0.75, 1.0, 0.85) * visore * (l < 3.0 ? 0.75 : (l < 6.0 ? 0.35 : (l < 9.0 ? 0.14 : 0.0)));
	}
	// Una lama di luce scivola sul metallo mentre si inclina.
	float lama = abs(p.x - 56.0 - piega * 190.0 + (p.y - 20.0) * 0.9);
	c += vec3(1.0, 0.90, 0.62) * smoothstep(15.0, 0.0, lama) * smoothstep(0.35, 0.75, chiaro) * step(p.y, 31.0) * 0.36;
	COLOR = vec4(floor(c * forte * 20.0 + 0.5) / 20.0, 1.0);
}
"""

var cinema: Node = null
var quadro: Node = null
var piano: Node2D = null
var dietro := false
var scie: Polygon2D
var aria: Polygon2D
var grani: Node2D
var addosso: Polygon2D
var t := 0.0
var caso := RandomNumberGenerator.new()

var era := Transform2D.IDENTITY
var sta := Transform2D.IDENTITY
var visto := false
var dove := Vector2.ZERO
var corre := Vector2.ZERO
var rollio := 0.0
var rollio_v := 0.0
var scarto := Vector2.ZERO
var scarto_v := Vector2.ZERO
var becco := 0.0
var becco_v := 0.0
## L'ultimo posto in cui e' stata disegnata: chi vuole appoggiarle qualcosa parte da qui.
var ultimo := Transform2D.IDENTITY
var tracce := []
var anelli := []
var volanti := []
var prossimo_anello := 0.0
var colore := 0.0
## Quando ci viene incontro, quel che lascia corre indietro verso il punto da cui scappa.
var fuga := Vector2.INF
var tira := 1.5


func prepara(cinema_: Node, quadro_: Node, piano_: Node2D, da_dietro: bool) -> void:
	cinema = cinema_
	quadro = quadro_
	piano = piano_
	dietro = da_dietro
	name = "Volo"
	process_physics_priority = 100002
	caso.seed = 86
	var tutto := Rect2(-300, -60, 856, 344)
	aria = cinema._strato("NaveAria", PIEGA, tutto)
	quadro.add_child(aria)
	scie = cinema._strato("NaveScie", SCIE.replace("%COMUNE%", cinema.COMUNE), tutto)
	quadro.add_child(scie)
	grani = Node2D.new()
	grani.name = "NaveGrani"
	grani.draw.connect(_disegna)
	quadro.add_child(grani)
	# Il gioco la fa gia' scivolare fra un passo e l'altro: da qui in poi lo facciamo noi, col suo peso.
	piano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sta = piano.transform
	era = sta


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(piano):
		return
	era = sta
	sta = piano.transform
	if era.get_scale().x > sta.get_scale().x * 1.6 or sta.get_scale().x > era.get_scale().x * 1.6:
		era = sta
		visto = false


## Un colpo: la spinta di un'esplosione, o i motori che si accendono.
func urto(verso: Vector2, forza: float) -> void:
	scarto_v += verso * 60.0 * forza
	rollio_v += (1.6 if verso.x >= 0.0 else -1.6) * forza
	becco_v += 1.8 * forza


func smonta() -> void:
	for n in [scie, aria, grani, addosso]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	if piano != null and is_instance_valid(piano):
		RenderingServer.canvas_item_set_transform(piano.get_canvas_item(), piano.transform)
		piano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	queue_free()


## accesa: se spinge. spinta: quanto. agitata: quanto la scuote quel che ha attorno. Restituisce dove l'ha disegnata.
func passo(delta: float, accesa: bool, spinta: float, agitata: float, luce := 1.0) -> Transform2D:
	t += delta
	var base := era.interpolate_with(sta, Engine.get_physics_interpolation_fraction()) if get_tree().physics_interpolation else sta
	var scala := maxf(base.get_scale().x, 0.01)
	var qui := base * PERNO
	var d := clampf(delta, 0.001, 0.05)
	if not visto:
		visto = true
		dove = qui
		corre = Vector2.ZERO
	# Quanto corre, in lunghezze di nave: lontana o vicina, si muove con la stessa grazia.
	var ora: Vector2 = (qui - dove) / d / (scala * 112.0)
	dove = qui
	var prima := corre
	corre = corre.lerp(ora.limit_length(3.0), 1.0 - exp(-d * 6.0))
	var preme: Vector2 = (corre - prima) / d
	# In virata si inclina verso dove va; il resto e' il respiro di chi galleggia nel vuoto.
	var vuole := clampf(corre.x * 0.42, -0.30, 0.30)
	vuole += (0.052 * sin(t * 1.15) + 0.026 * sin(t * 2.63 + 1.0)) * (0.7 + agitata * 0.8)
	var sbanda := Vector2(3.4 * sin(t * 0.93 + 0.6) + 1.3 * sin(t * 2.17), 2.6 * sin(t * 1.31) + 1.1 * sin(t * 2.71 + 2.0)) * (0.55 + agitata * 0.75)
	var passi_ := 1 + int(d / 0.012)
	var h := d / float(passi_)
	for i in passi_:
		rollio_v += ((vuole - rollio) * 38.0 - rollio_v * 5.2) * h
		rollio += rollio_v * h
		scarto_v += ((sbanda - scarto) * 26.0 - scarto_v * 5.0 - preme * 7.0) * h
		scarto += scarto_v * h
		becco_v += ((0.045 * sin(t * 1.7 + 0.4) * (0.6 + agitata) - clampf(corre.y, -1.0, 1.0) * 0.10 - becco) * 30.0 - becco_v * 5.5) * h
		becco += becco_v * h
	# Da vicinissimo si calma: riempie lo schermo.
	var quanto := clampf(2.2 / scala, 0.0, 1.0)
	var trema := Vector2(sin(t * 71.0) + 0.6 * sin(t * 113.0 + 1.0), sin(t * 83.0 + 2.0) + 0.6 * sin(t * 127.0)) * (0.10 + 0.20 * maxf(spinta - 0.8, 0.0) + 0.45 * agitata * agitata) * float(accesa)
	var suo := Transform2D(rollio * lerpf(0.5, 1.0, quanto), Vector2.ZERO)
	suo = suo * Transform2D(Vector2(1.0 - absf(rollio) * 0.10, 0.0), Vector2(rollio * 0.16, 1.0 + clampf(becco, -0.16, 0.16)), Vector2.ZERO)
	suo.origin = PERNO + (scarto + trema) * quanto - suo.basis_xform(PERNO)
	ultimo = base * suo
	RenderingServer.canvas_item_set_transform(piano.get_canvas_item(), ultimo)
	_motori(d, accesa, spinta, scala, luce)
	_vesti(spinta if accesa else 0.0, luce)
	return ultimo


## Se n'e' andata: quel che si e' lasciata dietro si consuma da solo.
func resta(delta: float) -> void:
	t += delta
	_motori(clampf(delta, 0.001, 0.05), false, 0.9, 1.0, 1.0)


func _motori(d: float, accesa: bool, spinta: float, scala: float, luce: float) -> void:
	var vita := 0.62 + 0.42 * spinta
	if accesa:
		var riga := [t, scala]
		for b in BOCCHE:
			riga.append(ultimo * b)
		tracce.push_front(riga)
	while tracce.size() > 0 and t - tracce[-1][0] > vita:
		tracce.pop_back()
	var punti := PackedVector4Array()
	var n := tracce.size()
	for m in 3:
		var bocca := 4.6 if m == 2 else 2.9
		for i in PASSI:
			# Fitti vicino alla nave, radi in coda.
			var u := pow(float(i) / float(PASSI - 1), 1.5)
			var j := int(round(u * float(n - 1))) if n > 1 else -1
			if j < 0:
				punti.append(Vector4.ZERO)
				continue
			var r: Array = tracce[j]
			var vecchia: float = (t - r[0]) / vita
			var largo: float = bocca * r[1] * (0.75 + 1.5 * vecchia) * (0.8 + 0.2 * spinta)
			var p: Vector2 = r[2 + m]
			if fuga.is_finite():
				var k := exp(-(t - r[0]) * tira)
				p = fuga + (p - fuga) * k
				largo *= maxf(k, 0.12)
			punti.append(Vector4(p.x, p.y, clampf(largo, 0.45, 20.0), pow(maxf(1.0 - vecchia, 0.0), 1.5) * luce * clampf(1.15 - r[1] * 0.13, 0.25, 1.0) * minf(spinta, 1.25)))
	# Gli anelli del campo.
	prossimo_anello -= d
	if accesa and spinta > 0.35 and prossimo_anello <= 0.0 and scala < 4.0:
		prossimo_anello = 0.17 / clampf(spinta, 0.5, 2.0)
		var lungo := corre if corre.length() > 0.02 else Vector2.DOWN
		anelli.push_front([t, (ultimo * BOCCHE[0] + ultimo * BOCCHE[1] + ultimo * BOCCHE[2]) / 3.0, scala, -lungo.normalized() * scala * 16.0, ultimo.get_rotation()])
		if anelli.size() > ANELLI:
			anelli.pop_back()
	var ann := PackedVector4Array()
	var gir := PackedVector4Array()
	for i in ANELLI:
		if i >= anelli.size():
			ann.append(Vector4.ZERO)
			gir.append(Vector4(1, 0, 3, 0))
			continue
		var a: Array = anelli[i]
		var eta: float = (t - a[0]) / 0.95
		var c: Vector2 = a[1] + a[3] * eta
		var gr := 1.0
		if fuga.is_finite():
			gr = exp(-(t - a[0]) * tira)
			c = fuga + (a[1] - fuga) * gr
		var f := sin(PI * minf(eta * 1.2 + 0.08, 1.0)) if eta < 1.0 else 0.0
		ann.append(Vector4(c.x, c.y, maxf(a[2] * (17.0 + 34.0 * eta) * gr, 1.0), f * (0.50 if dietro else 0.26) * luce))
		gir.append(Vector4(cos(a[4]), sin(a[4]), 2.7, 0.0))
	for n_ in [scie, aria]:
		var m: ShaderMaterial = n_.material
		m.set_shader_parameter("passi", punti)
		m.set_shader_parameter("t", t)
	scie.material.set_shader_parameter("anelli", ann)
	scie.material.set_shader_parameter("giri", gir)
	aria.material.set_shader_parameter("forza", clampf(spinta, 0.3, 1.6))
	var fredda := Color(0.20, 0.34, 1.0).lerp(Color(0.95, 0.36, 0.20), colore)
	var viva := Color(0.66, 0.90, 1.0).lerp(Color(1.0, 0.88, 0.66), colore)
	scie.material.set_shader_parameter("fredda", Vector3(fredda.r, fredda.g, fredda.b))
	scie.material.set_shader_parameter("viva", Vector3(viva.r, viva.g, viva.b))
	# Sbuffi e scintille che il campo si lascia dietro.
	if accesa:
		var quante := spinta * d * 46.0 + caso.randf()
		while quante >= 1.0 and volanti.size() < 190:
			quante -= 1.0
			var b: Vector2 = ultimo * (BOCCHE[caso.randi() % 3] + Vector2(caso.randf_range(-3.0, 3.0), caso.randf_range(-2.0, 2.0)))
			var v: Vector2 = -corre.normalized() * scala * caso.randf_range(10.0, 60.0) + Vector2(caso.randf_range(-1.0, 1.0), caso.randf_range(-1.0, 1.0)) * scala * 26.0
			volanti.append([b, v, 0.0, caso.randf_range(0.25, 1.0), scala, 0 if caso.randf() < 0.62 else 1])
	var restano := []
	for g in volanti:
		g[2] += d
		if g[2] < g[3]:
			g[0] += g[1] * d
			g[1] *= exp(-d * 1.7)
			restano.append(g)
	volanti = restano
	grani.queue_redraw()


func _disegna() -> void:
	for g in volanti:
		var v: float = g[2] / g[3]
		if g[5] == 1:
			# Uno sbuffo: si gonfia e svanisce, a scacchi di pixel come il fumo dell'atterraggio.
			var r := clampf(g[4] * (1.2 + 3.4 * v), 0.6, 9.0)
			var c := Color(0.52, 0.62, 0.86).lerp(Color(0.80, 0.55, 0.45), colore)
			c.a = 0.20 * (1.0 - v)
			var n := int(ceil(r))
			for y in range(-n, n + 1):
				var largo := sqrt(maxf(r * r - float(y * y), 0.0))
				if largo >= 0.5:
					grani.draw_rect(Rect2((g[0] + Vector2(-largo, y)).floor(), Vector2(ceilf(largo * 2.0), 1.0)), c)
		else:
			var c := Color(0.80, 0.95, 1.0).lerp(Color(0.25, 0.45, 1.0), v).lerp(Color(1.0, 0.62, 0.30), colore * 0.8)
			c.a = 1.0 - v * v
			grani.draw_rect(Rect2((g[0] * 2.0).floor() * 0.5, Vector2.ONE * (0.5 if g[4] < 0.7 else 1.0)), c)


func _vesti(spinta: float, luce: float) -> void:
	if addosso == null:
		var foglio: Texture2D = cinema._disegno(piano)
		if foglio == null:
			return
		addosso = cinema._strato("NaveLuce", ADDOSSO, Rect2(0, 0, 112, 46))
		addosso.material.set_shader_parameter("disegno", foglio)
		addosso.material.set_shader_parameter("foglio", foglio.get_size())
		addosso.material.set_shader_parameter("dietro", 1.0 if dietro else 0.0)
		piano.add_child(addosso)
	var m: ShaderMaterial = addosso.material
	var viva := Color(0.66, 0.90, 1.0).lerp(Color(1.0, 0.82, 0.60), colore)
	m.set_shader_parameter("t", t)
	m.set_shader_parameter("spinta", spinta)
	m.set_shader_parameter("piega", rollio)
	m.set_shader_parameter("forte", luce)
	m.set_shader_parameter("viva", Vector3(viva.r, viva.g, viva.b))


## Le sue scie stanno sotto di lei; se si allontana, la fiamma le sta davanti, verso di noi.
func ordina() -> void:
	if aria.get_index() > piano.get_index():
		quadro.move_child(aria, piano.get_index())
	for n in [scie, grani]:
		if dietro:
			if n.get_index() < piano.get_index():
				quadro.move_child(n, -1)
		else:
			if n.get_index() > piano.get_index():
				quadro.move_child(n, piano.get_index())
