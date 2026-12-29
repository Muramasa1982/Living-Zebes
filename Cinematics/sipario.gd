extends "res://telone.gd"
## I boss di Super Metroid: Rebirth, ognuno con la sua presentazione, fatta con i disegni e i suoni del gioco stesso. Non ce n'e' una uguale
## a un'altra: ognuna racconta com'e' fatto quel boss e che cosa sa fare, senza bruciare la sua entrata. Ridley su Ceres non ce l'ha, perche'
## nel gioco esce dall'ombra da solo. Il gioco sta fermo mentre va e riprende dal punto esatto in cui era. Si salta con un tasto qualunque.
## Per spegnerle: un file vuoto di nome "senza-boss.txt" accanto al gioco.

const TERRA := 214.0
## Di che cosa e' fatto ognuno, per la grana che compare da vicino: 1 pelle, 2 pietra, 3 cervello, 4 metallo, 5 squame.
const GRANA := {"torizo": 2, "spore": 1, "kraid": 5, "crocomire": 1, "phantoon": 1, "botwoon": 6, "draygon": 5, "dorato": 4, "ridley": 1, "cervello": 3}
const BATTITI := [0.8, 1.7, 2.6, 3.5, 4.4, 5.3, 6.2, 7.1, 8.0, 8.9, 9.8, 10.7]
const MACCHINE := ["vetro", "tubo"]
var FINE: Shader = null
var fini: ShaderMaterial = null
var pieghe: ImageTexture = null
var dura := 12.0
var c0 := Transform2D.IDENTITY


func _nomi(b) -> Array:
	return b.pics.values()


func _leggi() -> void:
	var tutti = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("assets/pictures.json")))
	var trovati := {}
	if tutti is Dictionary:
		var p: Dictionary = tutti.get("pictures", tutti)
		for r in dati:
			for nome in _nomi(dati[r]):
				if p.has(nome):
					trovati[nome] = p[nome]
	_letto.call_deferred(trovati)


## I disegni di una scena.
func _prepara(b) -> bool:
	disegni.clear()
	sagome.clear()
	for k in b.pics:
		var i := _immagine(b.pics[k])
		if i == null:
			return false
		if b.has("colori") and k.begins_with("passo"):
			_ricolora(i, b.colori, int(k.trim_prefix("passo")))
		disegni[k] = ImageTexture.create_from_image(i)
		if k == "vetro":
			disegni["vasca"] = ImageTexture.create_from_image(_senza_cavi(i))
		if b.get("sagome", []).has(k):
			var s: Image = i.duplicate()
			s.adjust_bcs(1000.0, 1.0, 0.0)
			sagome[k] = ImageTexture.create_from_image(s)
		if b.get("grigi", []).has(k):
			var g: Image = i.duplicate()
			g.adjust_bcs(0.92, 0.95, 0.0)
			disegni[k + "_pietra"] = ImageTexture.create_from_image(g)
	return true


## La vasca senza i suoi cavi: da vicino si ridisegnano uno per uno (vedi _cavo).
func _senza_cavi(i: Image) -> Image:
	var v: Image = i.duplicate()
	for y in v.get_height():
		for x in v.get_width():
			var c := v.get_pixel(x, y)
			if c.a > 0.5 and absf(c.r - c.b) < 0.02 and absf(c.r - c.g) < 0.02 and (x < 25 or x > 38):
				v.set_pixel(x, y, Color(0, 0, 0, 0))
	return v


## Certi boss nel gioco cambiano colori rispetto al disegno: qui prendono quelli veri. Solo il pezzo che si vede.
func _ricolora(i: Image, colori: Dictionary, passo: int) -> void:
	var cambia := {}
	for k in colori:
		cambia[Color(k).to_rgba32()] = Color(colori[k])
	var f: Array = PASSI[passo]
	for y in range(f[1], f[1] + f[3]):
		for x in range(f[0] - 199, f[0] - 199 + f[2]):
			var c := i.get_pixel(x, y).to_rgba32()
			if cambia.has(c):
				i.set_pixel(x, y, cambia[c])


## Senza i due file le presentazioni si vedono come prima, con i disegni a grandi quadretti.
func _leggi_fine() -> void:
	var testo := FileAccess.get_file_as_string("res://dettaglio.gdshader")
	var i := Image.new()
	if testo == "" or i.load_png_from_buffer(FileAccess.get_file_as_bytes("res://pieghe.png")) != OK:
		return
	pieghe = ImageTexture.create_from_image(i)
	FINE = Shader.new()
	FINE.code = testo


## Dove si disegna, con cio' che rifinisce i disegni quando ci si avvicina (dettaglio.gdshader).
func _foglio() -> void:
	figura = Node2D.new()
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figura.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	figura.draw.connect(_disegna)
	fini = null
	if FINE == null:
		_leggi_fine()
	if FINE != null:
		fini = ShaderMaterial.new()
		fini.shader = FINE
		fini.set_shader_parameter("pieghe", pieghe)
		figura.material = fini


## Il colore di un disegno mostrato `z` volte piu' grande: l'alfa oltre 8 dice allo shader di rifinirlo.
func _vicino(colore: Color, z: float, k := "") -> Color:
	return Color(colore.r, colore.g, colore.b, colore.a + (24.0 if k in ["vasca", "missile", "preso"] else 16.0 if k in MACCHINE else 8.0)) if fini != null and z > 1.2 else colore


## Quanto si muove la carne da vicino. I due Torizo sono statue finche' non si svegliano; le ombre di Ridley ondeggiano gia' da se'.
func _vivo() -> float:
	match boss.scena:
		"torizo":
			return 0.8 * _e(6.2, 6.8)
		"dorato":
			return 0.7 * _e(4.8, 5.4)
		"phantoon", "ridley":
			return 0.0
	return 1.0


## Per provarle da sole, fuori dal gioco.
func banco(b) -> void:
	_prepara(b)
	boss = b
	dura = b.dura
	salta = -1.0
	titolo = _lettere("cut_25")
	piccolo = titolo


func _apre(b) -> void:
	if not _prepara(b):
		return
	ciclo = get_tree().root.get_node_or_null("GameLoop")
	if ciclo == null:
		return
	boss = b
	dura = b.dura
	tempo = 0.0
	salta = -1.0
	fatti = {}
	caso.seed = hash(b.node)
	lingua = _lingua()
	titolo = _lettere("cut_25")
	piccolo = titolo
	forza = 1.0
	musiche.clear()
	for p in ciclo.find_children("*", "AudioStreamPlayer", true, false):
		if p.name == "MusicSoundEffects":
			forza = p.volume_linear
		elif p.name == "Music":
			musiche.append([p, p.process_mode])
			p.process_mode = Node.PROCESS_MODE_ALWAYS
	ciclo.set_meta("prima_del_sipario", ciclo.process_mode)
	ciclo.process_mode = Node.PROCESS_MODE_DISABLED
	tela = CanvasLayer.new()
	tela.layer = 120
	_foglio()
	tela.add_child(figura)
	add_child(tela)


func _va(delta: float) -> void:
	tempo += minf(delta, 0.05)
	if salta >= 0.0:
		salta += delta
	else:
		for i in boss.suoni.size():
			var s: Array = boss.suoni[i]
			if _una_volta("s%d" % i, s[0]):
				_suona(s[1], s[2], s[3])
	if tempo >= dura or salta >= 0.35 or not is_instance_valid(ciclo):
		_chiude()
		return
	figura.queue_redraw()


# ---------------------------------------------------------------- gli attrezzi

func _e(da: float, a: float) -> float:
	return smoothstep(da, a, tempo)


func _tra(da: float, a: float) -> float:
	return clampf((tempo - da) / (a - da), 0.0, 1.0)


## Un numero a caso, sempre lo stesso per lo stesso posto.
func _a(i: float, seme := 0.0) -> float:
	return fposmod(sin(i * 12.9898 + seme * 78.233) * 43758.5453, 1.0)


func _tinta() -> Color:
	return Color(boss.tinta[0], boss.tinta[1], boss.tinta[2])


## Un disegno, o un suo pezzo, con l'angolo in alto a sinistra in `dove`.
func _im(k: String, dove: Vector2, z := 1.0, colore := Color.WHITE, pezzo := Rect2(), ombra := false, girato := false) -> void:
	var d: Texture2D = (sagome if ombra else disegni).get(k)
	if d == null:
		return
	if pezzo.size == Vector2.ZERO:
		pezzo = Rect2(Vector2.ZERO, d.get_size())
	var su := Rect2(dove.round(), pezzo.size * z)
	if girato:
		su = Rect2(su.position + Vector2(su.size.x, 0), Vector2(-su.size.x, su.size.y))
	figura.draw_texture_rect_region(d, su, pezzo, _vicino(colore, z, k))


## Lo stesso, riga per riga: ogni riga scivola di lato, come facevano le onde sul Super Nintendo.
func _onda(k: String, dove: Vector2, z: float, colore: Color, ampia: float, lunga: float, corre: float, pezzo := Rect2(), ombra := false, una_ogni := 1) -> void:
	var d: Texture2D = (sagome if ombra else disegni).get(k)
	if d == null:
		return
	if pezzo.size == Vector2.ZERO:
		pezzo = Rect2(Vector2.ZERO, d.get_size())
	colore = _vicino(colore, z)
	var r := 0
	while r < int(pezzo.size.y):
		var x := roundf(sin(float(r) / lunga * TAU + tempo * corre) * ampia)
		figura.draw_texture_rect_region(d, Rect2(roundf(dove.x + x), roundf(dove.y) + r * z, pezzo.size.x * z, una_ogni * z), Rect2(pezzo.position.x, pezzo.position.y + r, pezzo.size.x, una_ogni), colore)
		r += una_ogni


func _parete(k: String, dx: float, dy: float, luce: Color, z := 1.0) -> void:
	figura.draw_texture_rect_region(disegni[k], Rect2(-8, -8, 444, 256), Rect2(dx, dy, 444.0 / z, 256.0 / z), _vicino(luce, z, "tubo"))


func _fascia(y: float, alta: float, colore: Color, dal_basso := true) -> void:
	var passi := 27
	for i in passi:
		var h := alta * float(i + 1) / float(passi)
		figura.draw_rect(Rect2(-40, y - h if dal_basso else y, 520, h), Color(colore.r, colore.g, colore.b, colore.a / float(passi) * 1.7))


func _angoli(quanto: float) -> void:
	for k in 28:
		var a := 1.0 - pow(1.0 - 0.12 * quanto, 0.25)
		var largo := 78.0 - k * 2.75
		figura.draw_rect(Rect2(-10, -10, largo, 260), Color(0, 0, 0, a))
		figura.draw_rect(Rect2(437 - largo, -10, largo, 260), Color(0, 0, 0, a))


func _lampo(quando: float, colore := Color.WHITE, svelto := 6.0, forte := 0.6) -> void:
	if tempo >= quando and tempo < quando + 1.0 / svelto:
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color(colore.r, colore.g, colore.b, forte * (1.0 - (tempo - quando) * svelto)))


## Quanto trema a questo istante, dopo ogni colpo.
func _colpi(quando: Array, forte := 3.0, dura_colpo := 0.45) -> float:
	var q := 0.0
	for t in quando:
		if tempo >= t and tempo < t + dura_colpo:
			q = maxf(q, forte * (1.0 - (tempo - t) / dura_colpo))
	return q


func _trema(q: float) -> void:
	base = c0 * Transform2D(0.0, Vector2(roundf(sin(tempo * 71.0) * q * 0.6), roundf(sin(tempo * 93.0 + 1.0) * q)))
	figura.draw_set_transform_matrix(base)


func _polvere_di(n: int, giu: float, colore: Color, da := 0.0, sparsa := 1.0) -> void:
	for i in n:
		var x := fposmod(_a(i, 1.0) * 440.0 + sin(tempo * 0.8 + i) * 7.0 * sparsa, 440.0) - 6.0
		var y := fposmod(_a(i, 2.0) * 250.0 + (tempo - da) * giu * (0.4 + _a(i, 3.0)), 250.0) - 5.0
		figura.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), Color(colore.r, colore.g, colore.b, colore.a * (0.35 + 0.65 * _a(i, 4.0)) * (0.6 + 0.4 * sin(tempo * 3.0 + i))))


func _bolle(n: int, colore: Color, svelte := 26.0) -> void:
	for i in n:
		var y := 250.0 - fposmod(_a(i, 7.0) * 260.0 + tempo * svelte * (0.5 + _a(i, 8.0)), 262.0)
		var x := _a(i, 9.0) * 430.0 + sin(tempo * 2.2 + i * 1.7) * 3.0
		_bolla(Vector2(x, y), 1 + int(_a(i, 10.0) * 2.6), Color(colore.r, colore.g, colore.b, colore.a * (0.4 + 0.6 * _a(i, 11.0))))


func _bolla(p: Vector2, r: int, colore: Color) -> void:
	p = p.floor()
	if r <= 1:
		figura.draw_rect(Rect2(p, Vector2.ONE), colore)
		return
	figura.draw_rect(Rect2(p.x + 1, p.y, r - 1, 1), colore)
	figura.draw_rect(Rect2(p.x + 1, p.y + r, r - 1, 1), colore)
	figura.draw_rect(Rect2(p.x, p.y + 1, 1, r - 1), colore)
	figura.draw_rect(Rect2(p.x + r, p.y + 1, 1, r - 1), colore)


## Sassi che cadono dal soffitto a ogni colpo.
func _sassi(quando: Array, quanti: int, k: String, colore: Color) -> void:
	for j in quando.size():
		var t: float = tempo - quando[j]
		if t < 0.0 or t > 2.0:
			continue
		for i in quanti:
			var x := _a(i, j + 20.0) * 420.0
			var y := -14.0 - _a(i, j + 21.0) * 46.0 + 0.5 * 300.0 * t * t
			if y < TERRA - 6.0:
				_im(k, Vector2(x, y), 1.0 if _a(i, j + 22.0) < 0.7 else 2.0, colore)
			else:
				var via := y - TERRA
				if via < 60.0:
					for s in 3:
						figura.draw_rect(Rect2(floorf(x + (s - 1) * via * 0.35), floorf(TERRA - 2.0 - sin(minf(via / 60.0, 1.0) * PI) * (6.0 + s * 3.0)), 1, 1), colore)


## Il nome, che arriva come un colpo, la riga e le parole sotto.
func _nome(quando: float, x := 22.0, y := 178.0) -> void:
	if tempo < quando:
		return
	var t := _tinta()
	var batte := maxf(1.0 - (tempo - quando) * 5.0, 0.0)
	var nome: String = boss.nome[lingua]
	var grande := 32 if nome.length() <= 8 else 24
	var dx := x - batte * 60.0
	if nome.length() > 9 and nome.contains(" "):
		var pezzi := nome.split(" ")
		_parole(titolo, pezzi[0], dx, y - 26.0, grande, Color(1, 1, 1))
		nome = pezzi[1]
	_parole(titolo, nome, dx, y, grande, Color(1, 1, 1).lerp(t, 0.12))
	var riga := 150.0 * _e(quando + 0.15, quando + 0.8)
	figura.draw_rect(Rect2(x, y + 6, riga, 2), t)
	figura.draw_rect(Rect2(x, y + 8, riga, 1), Color(0, 0, 0, 0.6))
	var sotto: String = boss.sotto[lingua]
	var quante := int(clampf((tempo - quando - 0.6) * 26.0, 0.0, sotto.length()))
	if quante > 0:
		_parole(piccolo, sotto.left(quante), x, y + 22.0, 8, Color(0.86, 0.9, 1.0))


func _disegna() -> void:
	if boss == null:
		return
	var schermo := figura.get_viewport_rect().size
	var s := maxf(schermo.x / 427.0, schermo.y / 240.0)
	c0 = Transform2D(0.0, Vector2(s, s), 0.0, (schermo - Vector2(427.0, 240.0) * s) * 0.5)
	base = c0
	if fini != null:
		fini.set_shader_parameter("scala", s)
		fini.set_shader_parameter("grana", GRANA.get(boss.scena, 1))
		fini.set_shader_parameter("ora", tempo)
		fini.set_shader_parameter("vivo", _vivo())
		fini.set_shader_parameter("batte", _colpi(BATTITI, 1.0, 0.7) if boss.scena == "cervello" else 0.0)
	figura.modulate.a = 1.0
	figura.draw_set_transform_matrix(c0)
	# Alla fine, o saltando, resta solo il nero, che si scioglie sul gioco.
	if tempo > dura - 0.62 or salta >= 0.0:
		var nero := 1.0 - _curva(dura - 0.55, dura) if salta < 0.0 else 1.0 - salta / 0.35
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, clampf(nero, 0.0, 1.0)))
		return
	var velo := _curva(0.0, 0.5)
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, velo))
	figura.modulate.a = velo
	call("_scena_" + boss.scena)
	figura.draw_set_transform_matrix(c0)
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, _curva(dura - 1.3, dura - 0.65)))
	var b := BANDA * _curva(0.0, 0.45)
	figura.draw_rect(Rect2(-40, -40, 520, 40 + b), Color.BLACK)
	figura.draw_rect(Rect2(-40, 240 - b, 520, 60), Color.BLACK)


# ---------------------------------------------------------------- Torizo: la pietra che si stacca

const PASSI := [[215, 18, 75, 90, 0, 2, 10], [219, 18, 72, 90, 4, 2, 6], [224, 17, 57, 91, 9, 1, 6], [226, 16, 45, 92, 11, 0, 6], [217, 16, 66, 92, 2, 0, 6], [217, 18, 73, 90, 2, 2, 10], [219, 17, 72, 91, 4, 1, 6], [226, 17, 56, 91, 11, 1, 6], [225, 16, 46, 92, 10, 0, 6], [215, 17, 70, 91, 0, 1, 6]]

func _passo(da: float) -> int:
	var ora := fmod(maxf(tempo - da, 0.0) * 60.0, 68.0)
	for i in 10:
		ora -= PASSI[i][6]
		if ora < 0.0:
			return i
	return 0


func _torizo(i: int, dove: Vector2, z: float, colore: Color, meno := 0.0) -> void:
	var f: Array = PASSI[i]
	_im("passo%d" % i, dove + Vector2(f[4], f[5]) * z, z, colore, Rect2(f[0] - meno, f[1], f[2], f[3]))


func _scena_torizo() -> void:
	var rotto := clampf((tempo - 3.3) / 2.9, 0.0, 1.0)
	_trema(_colpi([3.3, 4.3, 5.3], 1.6) + _colpi([6.9], 3.2, 1.2) + _colpi([6.4, 8.4, 9.4], 1.5, 0.3))
	_parete("fondo", 90.0 + tempo * 3.0, 34.0, Color(1.0, 0.9, 1.1) * (0.75 + 0.6 * _e(6.2, 6.7)))
	_angoli(1.0)
	if tempo < 6.4:
		# La statua di sempre: si sale piano dai piedi alle mani vuote, poi si vede intera, e la pietra comincia a cedere.
		var vicino := tempo < 3.2
		var z := 4.0 if vicino else 2.0
		var c := Vector2(213.0 - 37.0 * z, 120.0 - lerpf(74.0, 38.0, smoothstep(0.4, 3.1, tempo)) * z) if vicino else Vector2(213.0 - 37.0 * z, TERRA - 92.0 * z + 14.0)
		_alone(Vector2(213, 120), 130.0, Color(0.45, 0.55, 0.9), 0.20)
		if rotto <= 0.0:
			_im("passo0_pietra", c + Vector2(0, 2) * z, z, Color(0.46, 0.47, 0.56), Rect2(215, 18, 75, 90))
		else:
			for gy in 18:
				for gx in 15:
					# Cede prima al petto, poi verso le mani e i piedi.
					var soglia := clampf(Vector2(gx - 6.0, (gy - 6.0) * 0.8).length() / 15.0 + (_a(gx + gy * 15.0, 5.0) - 0.5) * 0.35, 0.02, 0.97)
					var pezzo := Rect2(215 + gx * 5, 18 + gy * 5, 5, 5)
					var qui := c + Vector2(gx * 5, 2 + gy * 5) * z
					if rotto > soglia:
						var fresco := maxf(1.0 - (rotto - soglia) * 9.0, 0.0)
						_im("passo0", qui, z, Color(1.0, 0.96, 0.9) * (0.9 + fresco * 0.75), pezzo)
					else:
						_im("passo0_pietra", qui, z, Color(0.46, 0.47, 0.56), pezzo)
			for gy in 18:
				for gx in 15:
					var soglia := clampf(Vector2(gx - 6.0, (gy - 6.0) * 0.8).length() / 15.0 + (_a(gx + gy * 15.0, 5.0) - 0.5) * 0.35, 0.02, 0.97)
					var eta := (rotto - soglia) * 2.9
					if eta <= 0.0 or eta > 1.2 or (gx + gy) % 2 == 1:
						continue
					var giu := c + Vector2(gx * 5.0 + (_a(gx * 7.0 + gy) - 0.5) * 34.0 * eta, 2 + gy * 5) * z + Vector2(0, 0.5 * 330.0 * eta * eta)
					if giu.y < TERRA:
						figura.draw_rect(Rect2(giu.floor(), Vector2(3, 3) if gx % 3 == 0 else Vector2(2, 2)), Color(0.44, 0.45, 0.54))
						figura.draw_rect(Rect2(giu.floor(), Vector2.ONE), Color(0.66, 0.68, 0.76))
		_polvere_di(40, 26.0, Color(0.7, 0.75, 0.9, 0.5))
	else:
		var z := 2.0
		var cammina := _passo(6.4)
		_alone(Vector2(300, 118), 130.0, _tinta(), 0.30)
		_torizo(cammina, Vector2(228.0 - (tempo - 6.4) * 3.0, TERRA - 92.0 * z + 2.0), z, Color.WHITE)
		_polvere_di(46, 40.0, Color(0.75, 0.72, 0.8, 0.7))
		_lampo(6.4, Color(1.0, 0.9, 0.7), 5.0, 0.8)
		_nome(7.7)


# ---------------------------------------------------------------- Spore Spawn: si scende lungo il gambo, e il fiore si apre

func _scena_spore() -> void:
	var scende := smoothstep(0.0, 1.0, _tra(0.3, 5.2))
	_trema(_colpi([7.6, 8.1], 2.0))
	_parete("fondo", 20.0, lerpf(0.0, 520.0, scende), Color(0.42, 0.62, 0.50))
	_angoli(1.0)
	_fascia(240.0, 90.0, Color(0.02, 0.10, 0.03, 0.8))
	# Il fiore pende dal soffitto e dondola: il gambo e' la sua catena di nodi.
	var fy := lerpf(610.0, 126.0, scende)
	var fx := lerpf(213.0, 304.0, _e(5.4, 7.0)) + sin(tempo * 1.15) * 13.0
	for i in 46:
		var k := float(i) / 45.0
		var y := lerpf(-30.0 - (1.0 - scende) * 80.0, fy - 40.0, k)
		if y > -20.0 and y < 250.0:
			_im("gambo", Vector2(lerpf(fx - sin(tempo * 1.15) * 13.0, fx, k * k) + sin(tempo * 1.15 - k * 2.0) * 5.0 * k - 8.0, y - 8.0), 1.0, Color(0.85, 0.9, 0.85))
	# Spore, sempre di piu': cadono piano, si accendono e si spengono.
	for i in 30:
		if float(i) / 30.0 > 0.15 + scende * 0.85:
			continue
		var py := fposmod(_a(i, 31.0) * 270.0 + tempo * (17.0 + 16.0 * _a(i, 32.0)), 270.0) - 14.0
		_im("spora%d" % (int(tempo * 6.0 + i) % 3), Vector2(_a(i, 33.0) * 430.0 + sin(tempo * 1.3 + i) * 12.0, py), 1.0, Color(1, 1, 1, 0.85))
	if fy < 330.0:
		var apre := [7.6, 7.75, 7.9, 8.05, 8.2, 8.35, 8.5]
		var f := 0
		for q in apre:
			if tempo >= q:
				f += 1
		if tempo > 8.7:
			f = 8 if int(tempo * 7.0) % 2 == 0 else 9
		# Chiuso respira: si gonfia appena.
		var respiro := 1.0 + (0.025 * sin(tempo * 2.4) if f == 0 else 0.0)
		var dove := Vector2(fx - 48.0 * 1.5 * respiro, fy - 63.0 * 1.5)
		if f >= 4:
			_alone(Vector2(fx, fy), 80.0 + 8.0 * sin(tempo * 9.0), Color(1.0, 0.72, 0.2), 0.75 * _e(8.1, 8.8))
		_im("fiore%d" % f, dove, 1.5 * respiro)
		if f >= 7:
			for i in 26:
				var eta := fposmod(tempo * 0.55 + _a(i, 41.0), 1.0)
				var via := Vector2.from_angle(_a(i, 42.0) * TAU) * eta * (40.0 + 80.0 * _a(i, 43.0))
				figura.draw_rect(Rect2((Vector2(fx, fy) + via + Vector2(0, eta * eta * 34.0)).floor(), Vector2.ONE), Color(1.0, 0.88, 0.35, 1.0 - eta))
	_nome(8.6)


# ---------------------------------------------------------------- Kraid: troppo grande per lo schermo

func _scena_kraid() -> void:
	var tonfi := [0.5, 1.4, 2.3, 3.2, 3.9]
	_trema(_colpi(tonfi, 3.4, 0.6) + _colpi([7.6], 4.0, 1.6) + (0.8 if tempo > 4.4 and tempo < 6.8 else 0.0))
	if tempo < 4.4:
		# Il pavimento vibra, piove pietra. Samus e' piccola, e qualcosa le passa davanti.
		_parete("fondo", 40.0, 20.0, Color(0.75, 0.6, 0.7) * (0.7 + 0.06 * _colpi(tonfi, 3.0)))
		_angoli(1.3)
		figura.draw_rect(Rect2(-40, TERRA - 12.0, 520, 60), Color(0.03, 0.01, 0.03))
		figura.draw_rect(Rect2(-40, TERRA - 12.0, 520, 1), Color(0.35, 0.12, 0.18))
		_im("samus", Vector2(70, TERRA - 12.0 - 62.0), 1.0, Color(0.05, 0.02, 0.05), Rect2(), true)
		_im("samus", Vector2(69, TERRA - 12.0 - 62.0), 1.0, Color(0.55, 0.42, 0.5))
		_sassi(tonfi, 13, "sassolino", Color(0.62, 0.50, 0.58))
		if tempo > 3.0:
			# L'artiglio sale da sotto, enorme, e si pianta.
			var su := 1.0 - pow(1.0 - _tra(3.0, 3.35), 3.0)
			var cala := pow(_tra(3.6, 3.9), 2.0)
			var q := Vector2(150.0, lerpf(250.0, 24.0, su) + cala * 40.0)
			_im("artiglio" if tempo < 3.6 else "pugno", q, 4.0, Color(0.8, 0.95, 0.8), Rect2(19, 1, 57, 56))
	elif tempo < 6.9:
		# Si sale lungo il suo ventre come davanti a un palazzo.
		var k := smoothstep(0.0, 1.0, _tra(4.4, 6.9))
		var z := 3.0
		_parete("fondo", 40.0, 120.0 - k * 60.0, Color(0.6, 0.5, 0.6) * 0.7)
		_im("corpo", Vector2(-60.0 - k * 60.0, lerpf(-216.0 * z + 236.0, 60.0, k)), z, Color(0.92, 1.0, 0.92), Rect2(0, 0, 216, 216))
		_fascia(240.0, 110.0, Color(0, 0, 0, 0.75))
		_fascia(0.0, 90.0, Color(0, 0, 0, 0.6), false)
		_angoli(1.0)
		_sassi([4.6, 5.4, 6.1], 9, "sassolino", Color(0.55, 0.58, 0.52))
	else:
		_parete("fondo", 70.0, 40.0, Color(0.8, 0.75, 0.8))
		_alone(Vector2(300, 100), 160.0, Color(0.4, 0.9, 0.45), 0.35)
		_angoli(0.8)
		var b := "chiusa"
		if tempo > 7.45:
			b = "bocca1"
		if tempo > 7.55:
			b = "bocca2"
		if tempo > 7.65 and tempo < 9.3:
			b = "bocca3"
		elif tempo >= 9.3:
			b = "bocca2" if tempo < 9.4 else ("bocca1" if tempo < 9.5 else "chiusa")
		var sale := (1.0 - pow(1.0 - _tra(6.9, 7.5), 3.0))
		var q := Vector2(196.0, 34.0 + (1.0 - sale) * 60.0 + sin(tempo * 1.4) * 1.5)
		_im("corpo", q + Vector2(0, 87), 1.0, Color.WHITE, Rect2(0, 0, 216, 216))
		_im(b, q, 1.0)
		figura.draw_rect(Rect2(-40, TERRA - 2.0, 520, 60), Color(0.03, 0.01, 0.03))
		# Per misura, Samus.
		_im("samus", Vector2(150, TERRA - 2.0 - 62.0), 1.0)
		_sassi([7.7, 8.3], 14, "sassolino", Color(0.62, 0.58, 0.52))
		_lampo(6.9, Color(0.7, 1.0, 0.7), 5.0, 0.7)
		_nome(8.2, 22.0, 116.0)


# ---------------------------------------------------------------- Crocomire: i passi, e poi la mole

func _scena_crocomire() -> void:
	var passi := [0.5, 1.3, 2.1, 2.9, 3.9, 4.9]
	_trema(_colpi(passi, 3.6, 0.4) + _colpi([6.9], 3.6, 1.7))
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0.10, 0.02, 0.02))
	_fascia(240.0, 190.0, Color(0.62, 0.14, 0.03, 0.75 + 0.10 * sin(tempo * 3.0)))
	_parete("fondo", 20.0 + tempo * 4.0, 0.0, Color(1.3, 0.8, 0.7))
	if tempo < 6.2:
		# Una mole passa dietro la roccia: avanza solo quando il piede cade.
		var avanti := 0.0
		for p in passi:
			avanti += smoothstep(p - 0.32, p + 0.05, tempo)
		var x := 470.0 - avanti * 92.0
		var giu := -5.0 * absf(sin(_tra(0.0, 6.0) * PI * 7.5))
		_im("chiusa", Vector2(x, TERRA - 116.0 * 1.75 + giu), 1.75, Color(0.30, 0.06, 0.05), Rect2(34, 24, 144, 116))
		_im("chiusa", Vector2(x - 1, TERRA - 116.0 * 1.75 + giu - 1.0), 1.75, Color(0.85, 0.24, 0.08, 0.35), Rect2(34, 24, 144, 116), true)
		_im("chiusa", Vector2(x + 1, TERRA - 116.0 * 1.75 + giu + 1.0), 1.75, Color(0.24, 0.05, 0.05), Rect2(34, 24, 144, 116))
		# Colonne di roccia, vicine a noi.
		for c in [[-30.0, 70.0], [112.0, 34.0], [236.0, 52.0], [372.0, 90.0]]:
			for r in 60:
				var largo: float = c[1] * (0.62 + 0.38 * absf(r / 30.0 - 1.0)) + _a(r, c[0]) * 5.0
				figura.draw_rect(Rect2(roundf(c[0] + (c[1] - largo) * 0.5 - tempo * 2.0), r * 4.0, roundf(largo), 4), Color(0.05, 0.015, 0.02))
				figura.draw_rect(Rect2(roundf(c[0] + (c[1] - largo) * 0.5 - tempo * 2.0) + roundf(largo) - 1, r * 4.0, 1, 4), Color(0.45, 0.12, 0.05, clampf(r / 60.0, 0.0, 1.0)))
		_sassi(passi, 10, "sasso", Color(0.75, 0.45, 0.35))
	else:
		_alone(Vector2(290, 130), 150.0, _tinta(), 0.35)
		var entra := 1.0 - pow(1.0 - _tra(6.2, 6.8), 3.0)
		var b := "chiusa"
		if tempo > 6.75:
			b = "socchiusa"
		if tempo > 6.88 and tempo < 8.7:
			b = "spalancata"
		elif tempo >= 8.7 and tempo < 8.85:
			b = "socchiusa"
		elif tempo > 9.4 and tempo < 10.2:
			b = "slancio"
		var z := 1.5
		_im(b, Vector2(208.0 + (1.0 - entra) * 250.0, TERRA - 124.0 * z + 4.0), z, Color.WHITE, Rect2(34, 16, 144, 124))
		if b == "spalancata":
			for i in 14:
				var eta := fposmod(tempo * 1.3 + _a(i, 51.0), 1.0)
				figura.draw_rect(Rect2((Vector2(214.0, 78.0) + Vector2(-60.0 * eta * _a(i, 52.0) - 8.0, 70.0 * eta * eta + 10.0 * _a(i, 53.0))).floor(), Vector2(1, 2)), Color(0.75, 1.0, 0.7, 1.0 - eta))
		_sassi([6.9, 7.6], 12, "sasso", Color(0.8, 0.5, 0.4))
		_lampo(6.2, Color(1.0, 0.5, 0.2), 5.0, 0.7)
	_polvere_di(50, -38.0, Color(1.0, 0.5, 0.18, 0.9))
	_angoli(0.9)
	_nome(7.6)


# ---------------------------------------------------------------- Phantoon: la nave morta, i suoi spettri, le fiamme. Lui si intuisce appena

func _scena_phantoon() -> void:
	# Le luci di una nave senza energia: vanno e vengono.
	var vacilla := 0.30 + 0.25 * maxf(sin(tempo * 23.0) * sin(tempo * 7.3 + 1.0), 0.0) + (0.5 if fposmod(tempo * 1.7, 1.0) < 0.06 else 0.0)
	vacilla *= 1.0 - 0.75 * _e(3.4, 4.2)
	_trema(_colpi([7.6], 1.6, 1.0))
	_onda("fondo", Vector2(-20.0, -8.0), 1.8, Color(vacilla * 1.6, vacilla * 1.7, vacilla * 1.9), 3.0 * _e(6.0, 8.0), 40.0, 2.6, Rect2(4, 40, 252, 146), false, 2)
	_angoli(1.4)
	for g in [[0.9, 1.6, 78.0, 96.0, 2.0], [1.9, 2.5, 296.0, 74.0, 2.0], [2.8, 3.5, 150.0, 58.0, 4.0]]:
		if tempo > g[0] and tempo < g[1]:
			var k: float = (tempo - g[0]) / (g[1] - g[0])
			var a: float = sin(k * PI) * 0.8
			_onda("spettro%d" % (int(tempo * 9.0) % 3), Vector2(g[2], g[3] - k * 10.0), g[4], Color(0.75, 0.95, 1.0, a), 2.0 + k * 5.0, 11.0, 13.0)
	if tempo > 3.7:
		# Otto fiamme si accendono in cerchio, una per volta, e girano intorno a un posto vuoto.
		var centro := Vector2(lerpf(213.0, 300.0, _e(7.4, 8.4)), 116.0)
		var raggio := lerpf(82.0, 60.0, _e(6.0, 7.6)) + 3.0 * sin(tempo * 2.0)
		var spegne := _tra(9.4, 10.7)
		var corpo := _e(7.5, 8.4) * (1.0 - _e(9.7, 10.6))
		if corpo > 0.0:
			var ampia := lerpf(16.0, 4.0, _e(7.5, 8.8)) + 22.0 * _e(9.7, 10.6)
			var c := centro - Vector2(35, 56) * 1.25
			_alone(centro, 96.0, Color(0.3, 0.55, 1.0), 0.4 * corpo)
			_onda("corpo", c, 1.25, Color(0.55, 0.80, 1.15, 0.66 * corpo), ampia, 34.0, 5.0, Rect2(5, 0, 70, 96))
			_onda("tentacoli", c + Vector2(11, 96) * 1.25, 1.25, Color(0.55, 0.80, 1.15, 0.58 * corpo), ampia, 34.0, 5.0, Rect2(0, 0, 48, 16))
			_onda("occhio", c + Vector2(19, 56) * 1.25, 1.25, Color(0.55, 0.80, 1.15, 0.66 * corpo), ampia, 34.0, 5.0 , Rect2())
		for i in 8:
			var nasce := 3.8 + i * 0.30
			if tempo < nasce or spegne > float(i + 1) / 8.5:
				continue
			var a := tempo * 1.15 + i * TAU / 8.0
			var p := centro + Vector2(cos(a), sin(a) * 0.86) * raggio
			var acceso := smoothstep(0.0, 0.25, tempo - nasce)
			_alone(p, 24.0, Color(0.2, 0.5, 1.0), 0.75 * acceso)
			_im("fiamma%d" % (int(tempo * 10.0 + i) % 3), p - Vector2(8, 22), 1.0, Color(1, 1, 1, acceso))
	_polvere_di(26, -9.0, Color(0.5, 0.75, 1.0, 0.7))
	_nome(8.4)


# ---------------------------------------------------------------- Botwoon: qualcosa passa dentro il muro

const BUCHI := [Vector2(92, 74), Vector2(338, 78), Vector2(76, 168), Vector2(346, 170), Vector2(236, 122)]
const DIREZIONI := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]

func _serpe(da: Vector2, a: Vector2, k: float, z: float) -> void:
	var mezzo := (da + a) * 0.5 + (a - da).orthogonal().normalized() * 44.0
	var prima := Vector2.ZERO
	for i in range(15, -1, -1):
		var q := k * 1.75 - i * 0.05
		if q <= 0.0 or q >= 1.0:
			continue
		var p := da.lerp(mezzo, q).lerp(mezzo.lerp(a, q), q)
		var v := (mezzo - da).lerp(a - mezzo, q)
		p += v.orthogonal().normalized() * sin(q * 15.0 - tempo * 7.0) * 5.0
		var d: String = DIREZIONI[posmod(roundi(v.angle() / (TAU / 8.0)), 8)]
		if i == 0:
			_im("testa_" + d, p - Vector2(20, 25) * z, z)
		elif i == 15:
			_im("coda_" + d, p - Vector2(8, 8) * z, z)
		else:
			_im("corpo_" + d, p - Vector2(8, 8) * z, z)


func _scena_botwoon() -> void:
	_trema(_colpi([7.0], 3.0, 0.8))
	var acqua := Color(0.72, 0.80, 1.15)
	for r in 64:
		var x := roundf(sin(r * 0.33 + tempo * 1.6) * 1.6)
		figura.draw_texture_rect_region(disegni.fondo, Rect2(-8, r * 4 - 8, 444, 4), Rect2(120.0 + x, 210 + r * 4, 444, 4), acqua)
	for i in BUCHI.size():
		var b: Vector2 = BUCHI[i]
		for r in range(-15, 16):
			var l := roundf(sqrt(maxf(225.0 - r * r, 0.0)) * 1.25)
			figura.draw_rect(Rect2(b.x - l - 2, b.y + r, l * 2 + 4, 1), Color(0.33, 0.27, 0.42) if r < 0 else Color(0.16, 0.12, 0.24))
		for r in range(-13, 14):
			var l := roundf(sqrt(maxf(169.0 - r * r, 0.0)) * 1.3)
			figura.draw_rect(Rect2(b.x - l, b.y + r + 1, l * 2, 1), Color(0.02, 0.01, 0.05))
	# Entra in un buco ed esce da un altro, sempre piu' in fretta.
	for g in [[0, 3, 1.0, 1.7], [1, 2, 2.8, 1.35], [3, 0, 4.1, 1.05], [2, 1, 5.05, 0.8]]:
		if tempo > g[2] and tempo < g[2] + g[3]:
			_serpe(BUCHI[g[0]], BUCHI[g[1]], (tempo - g[2]) / g[3], 1.35)
		for m in [[g[0], g[2]], [g[1], g[2] + g[3] * 0.6]]:
			var eta: float = tempo - m[1]
			if eta > 0.0 and eta < 1.1:
				for i in 12:
					var v := Vector2.from_angle(_a(i, m[1]) * TAU) * (12.0 + 18.0 * _a(i, 61.0)) * eta
					_bolla(BUCHI[m[0]] + v + Vector2(0, -34.0 * eta * eta), 1 + i % 3, Color(0.75, 0.92, 1.0, 0.9 * (1.0 - eta / 1.1)))
	if tempo > 6.75:
		# E poi esce verso di noi.
		var fuori := 1.0 - pow(1.0 - _tra(6.75, 7.15), 3.0)
		var z := lerpf(1.2, 5.0, fuori)
		var tana: Vector2 = BUCHI[3]
		var testa := tana.lerp(Vector2(290.0, 100.0 + sin(tempo * 1.7) * 4.0), fuori)
		for i in range(9, 0, -1):
			var k := 1.0 - i / 10.0
			var p := tana.lerp(testa + Vector2(34, 6), k) + Vector2(74.0 * fuori * sin(k * PI), sin(k * 5.0 + tempo * 2.4) * 4.0 * fuori)
			var zz := lerpf(1.2, 4.2, fuori * k)
			_im("corpo_left", p - Vector2(8, 8) * zz, zz, Color(0.62 + 0.38 * k, 0.62 + 0.38 * k, 0.66 + 0.34 * k))
		var aperta := tempo > 6.95 and tempo < 8.5 or tempo > 9.6 and tempo < 10.0
		_im("aperta" if aperta else "testa_left", testa - Vector2(20, 25) * z, z)
		_lampo(6.75, Color(0.8, 0.95, 1.0), 6.0, 0.5)
	_bolle(34, Color(0.7, 0.9, 1.0, 0.7))
	_fascia(0.0, 90.0, Color(0.25, 0.45, 0.8, 0.22), false)
	_angoli(1.1)
	_nome(7.7)


# ---------------------------------------------------------------- Draygon: i figli scappano, la madre passa, e dorme

func _scena_draygon() -> void:
	_trema(_colpi([9.1], 3.0, 1.4))
	for r in 64:
		var x := roundf(sin(r * 0.27 + tempo * 1.3) * 2.0)
		figura.draw_texture_rect_region(disegni.fondo, Rect2(-8, r * 4 - 8, 444, 4), Rect2(300.0 + x + tempo * 3.0, 40 + r * 4, 444, 4), Color(0.20, 0.42, 0.72).lerp(Color(0.10, 0.20, 0.42), r / 64.0))
	# Luce che filtra dall'alto.
	for i in 5:
		var x := 40.0 + i * 92.0 + sin(tempo * 0.5 + i) * 10.0
		var a := 0.05 + 0.03 * sin(tempo * 0.9 + i * 2.0)
		figura.draw_colored_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + 26, -10), Vector2(x - 22, 250), Vector2(x - 90, 250)]), Color(0.55, 0.85, 1.0, a))
	if tempo < 4.6:
		# I piccoli nuotano in fila. Poi sentono qualcosa, si voltano e scappano.
		for i in 6:
			var fugge := maxf(tempo - 3.25 - _a(i, 71.0) * 0.35, 0.0)
			var x := 455.0 + i * 38.0 - tempo * 82.0 + _a(i, 72.0) * 16.0 + fugge * (90.0 + fugge * 460.0)
			var y := 74.0 + _a(i, 73.0) * 92.0 + sin(tempo * 2.6 + i * 1.3) * 6.0
			var f := int(tempo * (7.0 if fugge <= 0.0 else 16.0) + i) % 4
			_im(("figlior%d" if fugge > 0.0 else "figlio%d") % f, Vector2(x, y), 1.0, Color(0.55, 0.78, 0.95))
	if tempo > 3.4 and tempo < 8.0:
		# La madre passa lontano, e non finisce mai.
		var x := 470.0 - (tempo - 3.4) * 235.0
		var y := 0.0 + sin(tempo * 1.1) * 8.0
		var c := Color(0.0, 0.012, 0.045, 0.90)
		_onda("coda4", Vector2(x, y) + Vector2(55, 65) * 3.0, 3.0, c, 3.0, 40.0, 3.0, Rect2(58, 1, 70, 61), true, 2)
		_onda("corpo", Vector2(x, y), 3.0, c, 3.0, 40.0, 3.0, Rect2(3, 0, 125, 116), true, 2)
		_onda("braccia0", Vector2(x, y) + Vector2(24, 37) * 3.0, 3.0, c, 3.0, 40.0, 3.0, Rect2(9, 0, 75, 54), true, 2)
	if tempo > 7.6:
		var entra := 1.0 - pow(1.0 - _tra(7.6, 8.7), 3.0)
		var z := 1.5
		var c := Vector2(218.0 + (1.0 - entra) * 230.0, 22.0 - (1.0 - entra) * 120.0 + sin(tempo * 1.6) * 4.0)
		_alone(c + Vector2(62, 60) * z, 130.0, Color(0.3, 0.75, 0.9), 0.30)
		var fc: int = [0, 1, 2, 3, 4, 5, 4, 3, 2, 1][int(tempo * 9.0) % 10]
		var cp: Array = [[82, 1, 47, 61, 79], [77, 1, 52, 61, 74], [69, 1, 59, 61, 66], [62, 1, 66, 61, 59], [58, 1, 70, 61, 55], [61, 1, 67, 61, 58]][fc]
		_im("coda%d" % fc, c + Vector2(cp[4], 65) * z, z, Color.WHITE, Rect2(cp[0], cp[1], cp[2], cp[3]))
		var urla := tempo > 9.1 and tempo < 10.4
		_im("gola" if urla else "corpo", c, z, Color.WHITE, Rect2(3, 0, 125, 116))
		# L'occhio ce l'ha chiuso, com'e' lei. Lo apre solo adesso.
		var o := 0
		if tempo > 9.0:
			o = [1, 2, 3][mini(int((tempo - 9.0) * 12.0), 2)]
		if tempo > 10.6:
			o = 4
		_im("occhio%d" % o, c + Vector2(29, 24) * z, z)
		var fb: int = [0, 1, 2, 3, 4, 5][int(tempo * 10.0) % 6]
		var bp: Array = [[9, 0, 75, 54, 24, 37], [20, 0, 66, 61, 35, 37], [37, 1, 41, 68, 52, 38], [33, 0, 43, 78, 48, 37], [25, 1, 53, 69, 40, 38], [17, 0, 69, 62, 32, 37]][fb]
		_im("braccia%d" % fb, c + Vector2(bp[4], bp[5]) * z, z, Color.WHITE, Rect2(bp[0], bp[1], bp[2], bp[3]))
	_bolle(46, Color(0.7, 0.95, 1.0, 0.75), 30.0)
	_angoli(1.2)
	_nome(9.4)


# ---------------------------------------------------------------- Torizo dorato: afferra il super missile e lo rilancia

func _scena_dorato() -> void:
	var z := 2.0
	_trema(_colpi([4.85], 1.6, 0.3) + _colpi([6.6], 4.0, 0.7) + _colpi([7.4, 8.6, 9.6], 1.6, 0.3) + _colpi([7.8], 2.6, 1.2))
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0.09, 0.02, 0.03))
	_fascia(240.0, 150.0, Color(0.45, 0.10, 0.03, 0.55 + 0.08 * sin(tempo * 2.6)))
	var luce := lerpf(0.45, 1.05, _e(6.6, 7.0))
	_onda("fondo", Vector2(-20.0, -8.0), 1.0, Color(luce, luce, luce), 1.4, 26.0, 3.2, Rect2(40, 150, 470, 256), false, 2)
	_angoli(1.0)
	var c := Vector2(222.0, TERRA - 92.0 * z + 2.0)
	if tempo < 6.6:
		# Sta immobile. Un riflesso d'oro gli scorre addosso, due volte.
		for gy in 23:
			for gx in 19:
				var qui := gx * 4.0 + gy * 2.2
				var b := exp(-pow((qui - (tempo - 0.7) * 70.0) / 9.0, 2.0)) + exp(-pow((qui - (tempo - 2.3) * 70.0) / 9.0, 2.0)) * 0.8
				var l := 0.20 + b * 1.05 + 0.55 * _e(4.8, 5.3)
				_im("passo0", c + Vector2(gx * 4, 2 + gy * 4) * z, z, Color(l * 1.05, l * 0.96, l * 0.85), Rect2(16 + gx * 4, 18 + gy * 4, 4, 4))
		var mano := c + Vector2(8, 46) * z
		if tempo > 4.0 and tempo < 4.85:
			var k := (tempo - 4.0) / 0.85
			var p := Vector2(lerpf(-40.0, mano.x - 24.0, k), mano.y - 2.0)
			for i in 16:
				figura.draw_rect(Rect2(floorf(p.x - 10.0 - i * 7.0), floorf(p.y + (_a(i + int(tempo * 30.0), 81.0) - 0.5) * 7.0), 3, 2), Color(1.0, 0.75 - i * 0.03, 0.35, 0.8 - i * 0.05))
			_alone(p, 34.0, Color(0.4, 1.0, 0.7), 0.6)
			_im("missile", p - Vector2(28, 24) * 2.0, 2.0)
		elif tempo >= 4.85 and tempo < 6.0:
			# Preso.
			var eta := tempo - 4.85
			if eta < 0.35:
				for i in 14:
					var v := Vector2.from_angle(_a(i, 82.0) * TAU) * 130.0 * eta
					figura.draw_rect(Rect2((mano + v).floor(), Vector2(2, 1)), Color(1.0, 0.95, 0.6, 1.0 - eta / 0.35))
			_im("preso", mano - Vector2(16, 11) * 2.0 + Vector2(roundf(sin(tempo * 60.0)) * (1.0 if eta > 0.7 else 0.0), 0), 2.0)
		elif tempo >= 6.0:
			var k := (tempo - 6.0) / 0.6
			var p := mano.lerp(Vector2(90, 130), k)
			var g := lerpf(2.0, 11.0, k * k)
			_alone(p, 20.0 + 90.0 * k, Color(0.4, 1.0, 0.7), 0.7)
			_im("preso", p - Vector2(11, 9) * g, g)
	else:
		_alone(Vector2(300, 118), 140.0, _tinta(), 0.40)
		_torizo(_passo(7.0), c - Vector2((tempo - 6.6) * 3.0, 0), z, Color.WHITE, 199.0)
		_lampo(6.6, Color(1.0, 0.97, 0.85), 1.6, 1.0)
		_nome(7.9)
	_polvere_di(44, -30.0, Color(1.0, 0.72, 0.25, 0.9))


# ---------------------------------------------------------------- Ridley: non si vede. Si vede la larva, e la sua ombra

func _scena_ridley() -> void:
	_trema(_colpi([3.5, 4.2, 4.9, 5.6, 6.3], 1.2, 0.3) + _colpi([7.0], 4.2, 1.8))
	var fuoco := _e(7.6, 8.1)
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0.15, 0.035, 0.05))
	_fascia(240.0, 230.0, Color(0.75, 0.20, 0.06, 0.62 + 0.10 * sin(tempo * 4.1) * sin(tempo * 2.3) + 0.3 * fuoco))
	_alone(Vector2(213, 90), 170.0, Color(1.0, 0.36, 0.12), 0.34)
	_parete("fondo", 60.0, 0.0, Color(1.5, 0.9, 0.85))
	if tempo > 3.0:
		# Le ali battono sulla parete: ogni colpo piu' grandi, piu' vicine.
		var k := _tra(3.0, 7.0)
		var z := lerpf(1.3, 4.4, k * k) + 0.9 * _e(7.0, 7.5)
		var giro := fposmod((tempo - 3.5) / 0.7, 1.0)
		var su := giro > 0.5
		var a := 0.72 * _e(3.0, 4.0) * (1.0 - 0.85 * _e(8.2, 8.8))
		var p := Vector2(lerpf(110.0, 214.0, _e(3.0, 6.0)), lerpf(70.0, 96.0, k) + sin(giro * TAU) * 4.0 * z)
		_onda("su" if su else "giu", p - Vector2(64, 30) * z, z, Color(0.03, 0.0, 0.02, a), 1.6, 15.0, 4.0, Rect2(), true)
	figura.draw_rect(Rect2(-40, TERRA - 14.0, 520, 60), Color(0.05, 0.01, 0.02))
	figura.draw_rect(Rect2(-40, TERRA - 14.0, 520, 1), Color(0.60, 0.18, 0.08))
	# La capsula di Ceres, a terra. La larva e' ancora viva.
	var viva := 0.75 + 0.25 * sin(tempo * 5.0)
	var cap := Vector2(318.0, TERRA - 14.0 - 32.0)
	var trema_cap := roundf(sin(tempo * 50.0)) if tempo > 3.4 and tempo < 7.6 and fposmod(tempo * 1.43, 1.0) < 0.3 else 0.0
	_alone(cap + Vector2(16, 16), 44.0, Color(0.3, 1.0, 0.4), 0.55 * viva * (1.0 - 0.6 * _e(5.6, 6.6)))
	_im("larva", cap + Vector2(trema_cap, 0), 2.0)
	_polvere_di(56, -34.0 - 40.0 * fuoco, Color(1.0, 0.55, 0.2, 1.0))
	if tempo > 7.9 and tempo < 9.4:
		# Una vampata, da fuori campo.
		var va := _tra(7.9, 8.4)
		for i in 210:
			var nasce := _a(i, 91.0) * 0.7
			var eta := tempo - 7.9 - nasce
			if eta < 0.0 or eta > 0.9:
				continue
			var p := Vector2(450.0 - eta * 560.0 * (0.7 + 0.5 * _a(i, 92.0)), 44.0 + _a(i, 93.0) * 60.0 + eta * 120.0 * (_a(i, 94.0) - 0.1))
			var g := roundf((2.0 + 7.0 * eta) * (0.5 + _a(i, 95.0)))
			var f := eta / 0.9
			figura.draw_rect(Rect2(p.floor() - Vector2(g, g) * 0.5, Vector2(g, g)), Color(1.0, 0.9, 0.5).lerp(Color(1.0, 0.35, 0.05), minf(f * 2.0, 1.0)).lerp(Color(0.25, 0.03, 0.03), maxf(f * 2.0 - 1.0, 0.0)) * Color(1, 1, 1, 0.85 * (1.0 - f * f)))
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color(1.0, 0.4, 0.1, 0.22 * va * (1.0 - _tra(8.6, 9.4))))
	if tempo > 7.05:
		# Tre artigli hanno segnato la pietra.
		for i in 3:
			var l := _tra(7.05 + i * 0.05, 7.22 + i * 0.05)
			for r in int(74.0 * l):
				var x := 150.0 + i * 24.0 - r * 0.42
				var largo := roundf(3.0 * sin(clampf(r / 74.0, 0.0, 1.0) * PI) + 1.0)
				figura.draw_rect(Rect2(roundf(x), 54.0 + r, largo, 1), Color(0.03, 0.0, 0.01))
				figura.draw_rect(Rect2(roundf(x) + largo, 54.0 + r, 1, 1), Color(1.0, 0.50, 0.18, 0.9 - 0.5 * _e(8.0, 10.0)))
	_lampo(7.0, Color(1.0, 0.45, 0.2), 5.0, 0.6)
	_angoli(1.1)
	_nome(8.5)


# ---------------------------------------------------------------- Mother Brain: il battito dentro le macchine

## I cavi che la tengono, nei punti del disegno della vasca: due per angolo, quello vicino a lei e quello di fuori.
const CAVI := [[Vector2(24.5, 1), Vector2(22.6, 9), Vector2(22.8, 17), Vector2(23.6, 24)], [Vector2(20.5, 1), Vector2(17.4, 7), Vector2(16.2, 13), Vector2(16.6, 18)]]

## Un cavo ad anelli, che ondeggia appena nel liquido e a ogni battito lascia passare un po' di luce.
func _cavo(punti: Array, c: Vector2, vz: float, sopra: bool, destra: bool, numero: int, batte: float) -> void:
	var anelli := 11 if punti == CAVI[0] else 8
	var alto := ceilf(absf(punti[3].y - punti[0].y) * vz / anelli)
	for i in anelli:
		var k := (i + 0.5) / anelli
		var a: Vector2 = punti[0].lerp(punti[1], k)
		var b: Vector2 = punti[1].lerp(punti[2], k)
		var d: Vector2 = punti[2].lerp(punti[3], k)
		var p := a.lerp(b, k).lerp(b.lerp(d, k), k)
		p.x += sin(tempo * 1.3 + numero * 1.9 + k * 2.4) * 0.55 * k * k
		if destra:
			p.x = 63.6 - p.x
		if not sopra:
			p.y = 63.4 - p.y
		var q := (c + (p - Vector2(32, 32)) * vz).round()
		var l := roundf(vz * (1.45 if i < anelli - 1 else 1.1))
		var y := q.y - roundf(alto * 0.5)
		# Il solco, e poi l'anello: scuro ai bordi, chiaro dove batte la luce.
		figura.draw_rect(Rect2(q.x - l + 2, y, l * 2 - 3, alto), Color(0.03, 0.03, 0.04))
		var h := maxf(alto - 2.0, 2.0)
		figura.draw_rect(Rect2(q.x - l, y + 1, l * 2 + 1, h), Color(0.09, 0.09, 0.11))
		figura.draw_rect(Rect2(q.x - l + 1, y + 1, l * 2 - 2, h), Color(0.22, 0.22, 0.25))
		figura.draw_rect(Rect2(q.x - l + 2, y + 1, roundf(l * 1.1), h), Color(0.38, 0.38, 0.42))
		figura.draw_rect(Rect2(q.x - l + 3, y + 1, roundf(l * 0.55), h), Color(0.60, 0.60, 0.64))
		figura.draw_rect(Rect2(q.x - l + 3, y + 1, roundf(l * 0.55), 1), Color(0.86, 0.87, 0.92))
		figura.draw_rect(Rect2(q.x - l + 1, y + h, l * 2 - 2, 1), Color(0.07, 0.07, 0.09))
		if i == anelli - 1:
			# La punta che entra in lei.
			var verso := 1.0 if sopra else -1.0
			for r in int(vz * 1.2):
				var m := maxf(l - 1.0 - r * 0.7, 1.0)
				figura.draw_rect(Rect2(q.x - m, q.y + verso * (alto * 0.5 + r), m * 2, 1), Color(0.30, 0.30, 0.34))
				figura.draw_rect(Rect2(q.x - m, q.y + verso * (alto * 0.5 + r), 1, 1), Color(0.75, 0.75, 0.8))
		if batte > 0.02:
			figura.draw_rect(Rect2(q.x - l, y + 1, l * 2 + 1, h), Color(1.0, 0.12, 0.1, 0.30 * batte * (0.4 + 0.6 * k)))


func _scena_cervello() -> void:
	var batte := _colpi(BATTITI, 1.0, 0.7)
	_trema(batte * 0.7 + _colpi([7.4], 3.0, 1.6))
	var allarme := (0.5 + 0.5 * sin(tempo * 7.0)) * _e(7.3, 7.6)
	if tempo < 4.2:
		# Si risale lungo i tubi, seguendo il battito.
		var su := tempo * 78.0
		_parete("fondo", 20.0, -su * 0.45, Color(0.8 + batte * 0.9, 0.8, 0.85), 1.6)
		_angoli(1.0)
		for c in [[40.0, 2.0, 1.0], [196.0, 2.0, 1.3], [340.0, 2.0, 0.9]]:
			var y0 := fposmod(su * c[2], 192.0) - 192.0
			for i in 4:
				_im("tubo", Vector2(c[0], y0 + i * 192.0), c[1], Color(0.62 + 0.5 * batte, 0.55, 0.60))
			# Il battito corre nel tubo come un bagliore.
			var onda_y := 250.0 - fposmod(tempo - 0.8, 0.9) * 420.0
			if tempo > 0.8 and onda_y > -40.0:
				_alone(Vector2(c[0] + 32.0, onda_y), 46.0, Color(1.0, 0.15, 0.12), 0.75)
	else:
		var z := lerpf(2.0, 3.0, _e(4.2, 7.4))
		var c := Vector2(lerpf(213.0, 300.0, _e(6.6, 7.8)), 112.0)
		_parete("fondo", 40.0, 30.0, Color(0.62 + batte * 0.5 + allarme * 0.8, 0.62 - allarme * 0.25, 0.68 - allarme * 0.25), 1.4)
		_angoli(1.0)
		_alone(c, 130.0, Color(1.0, 0.18, 0.16).lerp(Color(0.25, 0.8, 0.75), 1.0 - _e(6.8, 7.4)), 0.32 + 0.4 * batte)
		# Nella sua vasca: respira, e a ogni battito si gonfia appena. Non apre l'occhio: sa gia' chi c'e'.
		var gonfia := 1.0 + batte * 0.035
		var zz := z * gonfia
		var p := c - Vector2(23.5, 26.5) * zz
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
			_im("cervello", p + o, zz, Color(1.0, 0.3, 0.28, 0.6) if tempo > 7.3 else Color(0.35, 0.9, 0.85, 0.5), Rect2(4, 0, 47, 53), true)
		_im("cervello", p, zz, Color(1.35, 1.25, 1.25), Rect2(4, 0, 47, 53))
		var vz := z * 1.5
		if fini == null:
			_im("vetro", c - Vector2(32, 32) * vz, vz, Color(1, 1, 1, 0.92))
		else:
			_im("vasca", c - Vector2(32, 32) * vz, vz, Color(1, 1, 1, 0.92))
			var numero := 0
			for sopra in [true, false]:
				for destra in [false, true]:
					for quale in [1, 0]:
						_cavo(CAVI[quale], c, vz, sopra, destra, numero, batte)
						numero += 1
		for i in 18:
			var eta := fposmod(tempo * (0.25 + 0.2 * _a(i, 101.0)) + _a(i, 102.0), 1.0)
			_bolla(c + Vector2((_a(i, 103.0) - 0.5) * 48.0 * vz, (22.0 - eta * 46.0) * vz), 1 + i % 3, Color(0.6, 1.0, 0.95, 0.75 * sin(eta * PI)))
		if tempo > 7.3:
			figura.draw_rect(Rect2(-40, -40, 520, 320), Color(1.0, 0.05, 0.05, 0.13 * allarme))
	_lampo(4.2, Color(1.0, 0.3, 0.25), 4.0, 0.35)
	_nome(8.0)
