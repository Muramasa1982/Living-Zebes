extends "res://telone.gd"
## Apertura per Super Metroid: Rebirth: il filmato prima del titolo. Un minuto, con i disegni e le musiche del gioco e la voce di Samus.
## Si salta con un tasto qualunque. Per spegnerlo: un file vuoto di nome "senza-apertura.txt" accanto al gioco.

# Ogni scena: come si disegna, la frase che la guida, quanto dura almeno e quanto resta dopo la voce.
const SCENE := [
	["_spazio", "film1", 6.5, 1.6],
	["_metroid", "film2", 7.5, 1.2],
	["_pirati", "film3", 7.5, 1.2],
	["_pianeta", "film4", 5.5, 1.2],
	["_mondo", "film5", 8.4, 0.8],
	["_cacciatrice", "film6", 5.5, 1.4],
	["_luci", "film7", 5.5, 1.4],
	["_ritratto", "film8", 8.5, 3.4],
]
# Italiano, inglese, francese, spagnolo, portoghese. In italiano si leggono solo se la voce non c'e'.
const PAROLE := {
	film1 = ["LA PACE NON DURA MAI A LUNGO, NELLO SPAZIO PROFONDO", "PEACE NEVER LASTS LONG IN DEEP SPACE", "LA PAIX NE DURE JAMAIS, AU FOND DE L'ESPACE", "LA PAZ NUNCA DURA EN EL ESPACIO PROFUNDO", "A PAZ NUNCA DURA NO ESPAÇO PROFUNDO"],
	film2 = ["C'È UNA CREATURA CHE PROSCIUGA OGNI VITA. IL METROID", "THERE IS A CREATURE THAT DRAINS ALL LIFE. THE METROID", "UNE CRÉATURE ASPIRE TOUTE VIE. LE METROID", "HAY UNA CRIATURA QUE ABSORBE TODA VIDA. EL METROID", "HÁ UMA CRIATURA QUE SUGA TODA A VIDA. O METROID"],
	film3 = ["E C'È CHI LA VUOLE COME ARMA", "AND THERE ARE THOSE WHO WANT IT AS A WEAPON", "ET CERTAINS VEULENT EN FAIRE UNE ARME", "Y HAY QUIEN LA QUIERE COMO ARMA", "E HÁ QUEM A QUEIRA COMO ARMA"],
	film4 = ["TUTTO È COMINCIATO QUI. SU ZEBES", "IT ALL BEGAN HERE. ON ZEBES", "TOUT A COMMENCÉ ICI. SUR ZEBES", "TODO EMPEZÓ AQUÍ. EN ZEBES", "TUDO COMEÇOU AQUI. EM ZEBES"],
	film5 = ["UN MONDO DI PIOGGIA, ROCCIA E FUOCO", "A WORLD OF RAIN AND ROCK AND FIRE", "UN MONDE DE PLUIE, DE ROCHE ET DE FEU", "UN MUNDO DE LLUVIA, ROCA Y FUEGO", "UM MUNDO DE CHUVA, ROCHA E FOGO"],
	film6 = ["CI SONO GIÀ SCESA UNA VOLTA. DA SOLA", "I WENT DOWN THERE ONCE. ALONE", "J'Y SUIS DESCENDUE UNE FOIS. SEULE", "YA BAJÉ ALLÍ UNA VEZ. SOLA", "JÁ DESCI LÁ UMA VEZ. SOZINHA"],
	film7 = ["MA LAGGIÙ QUALCUNO HA RIACCESO LE LUCI", "BUT DOWN THERE SOMEONE TURNED THE LIGHTS BACK ON", "MAIS EN BAS, QUELQU'UN A RALLUMÉ LES LUMIÈRES", "PERO ALGUIEN HA VUELTO A ENCENDER LAS LUCES", "MAS LÁ EMBAIXO ALGUÉM REACENDEU AS LUZES"],
	film8 = ["IO SONO SAMUS ARAN. E STO TORNANDO", "I AM SAMUS ARAN. AND I AM GOING BACK", "JE SUIS SAMUS ARAN. ET J'Y RETOURNE", "SOY SAMUS ARAN. Y VOY A VOLVER", "EU SOU SAMUS ARAN. E ESTOU VOLTANDO"],
}
var film := {}
var va := false
var scena := 0
var nella := 0.0
var tempi := []
var frasi := []
var voce: AudioStreamPlayer
var musica: AudioStreamPlayer
var musica2: AudioStreamPlayer
var cielo: Polygon2D
var globo: Polygon2D
var sotto: Node2D
var costanti := {}
var aspetto := 0
var fine := -1.0
var suonati := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 940
	qui = OS.get_executable_path().get_base_dir()
	var letto = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("film/film.json")))
	var ripete := false
	for a in OS.get_cmdline_args():
		ripete = ripete or a.begins_with("--play")
	if OS.has_environment("APERTURA"):
		ripete = false
	if not (letto is Dictionary) or ripete or not FileAccess.file_exists(qui.path_join("assets/pictures.json")) or FileAccess.file_exists(qui.path_join("senza-apertura.txt")):
		set_process(false)
		return
	film = letto
	filo = WorkerThreadPool.add_task(_leggi)


func _leggi() -> void:
	var tutti = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("assets/pictures.json")))
	var trovati := {}
	if tutti is Dictionary:
		var p: Dictionary = tutti.get("pictures", tutti)
		var nomi: Array = film.disegni.values()
		for k in film.attori:
			nomi += _nomi(film.attori[k])
		for nome in nomi:
			if p.has(nome):
				trovati[nome] = p[nome]
	_letto.call_deferred(trovati)


func _process(delta: float) -> void:
	if va:
		_avanti(delta)
		return
	if not caricato:
		return
	var gioco := get_tree().root.get_node_or_null("GameLoop/Picture")
	if gioco == null:
		return
	var pronto := false
	for m in gioco.get_children():
		if not String(m.name) in ["ScreenDarkness", "WorldLight", "LightFields"] and m.get_child_count() > 0:
			pronto = true
	if not pronto:
		return
	_comincia()


func _comincia() -> void:
	for k in film.disegni:
		var i := _immagine(film.disegni[k])
		if i == null:
			set_process(false)
			return
		disegni[k] = ImageTexture.create_from_image(i)
		if k in ["samus", "nave", "retro"]:
			var s: Image = i.duplicate()
			s.adjust_bcs(1000.0, 1.0, 0.0)
			sagome[k] = ImageTexture.create_from_image(s)
	for k in film.attori:
		for nome in _nomi(film.attori[k]):
			var i := _immagine(nome)
			if i == null:
				set_process(false)
				return
			disegni[nome] = ImageTexture.create_from_image(i)
			var s: Image = i.duplicate()
			s.adjust_bcs(1000.0, 1.0, 0.0)
			sagome[nome] = ImageTexture.create_from_image(s)
	ciclo = get_tree().root.get_node_or_null("GameLoop")
	lingua = _lingua()
	piccolo = _lettere("cut_25")
	var forte := 0.8
	forza = 1.0
	for p in ciclo.find_children("*", "AudioStreamPlayer", true, false):
		if p.name == "MusicSoundEffects":
			forza = p.volume_linear
		elif p.name == "Music":
			forte = p.volume_linear
	ciclo.set_meta("prima_del_sipario", ciclo.process_mode)
	ciclo.process_mode = Node.PROCESS_MODE_DISABLED
	caso.seed = 7
	for k in 60:
		braci.append([caso.randf() * 440.0, caso.randf() * 240.0, 4.0 + caso.randf() * 13.0, caso.randf() * TAU, 0.25 + caso.randf() * 0.75])
	for s in SCENE:
		var suono: AudioStream = null
		var file := qui.path_join("voce/%s.ogg" % s[1])
		if lingua == 0 and FileAccess.file_exists(file):
			suono = AudioStreamOggVorbis.load_from_file(file)
		frasi.append(suono)
		tempi.append(maxf(s[2], (suono.get_length() if suono != null else 0.0) + s[3] + 0.7))
	voce = AudioStreamPlayer.new()
	voce.volume_linear = forza * 1.15
	add_child(voce)
	musica = _brano("introduction", forte)
	musica2 = _brano("samus_theme", forte)
	if musica != null:
		musica.play()
	tela = CanvasLayer.new()
	tela.layer = 119
	add_child(tela)
	sotto = Node2D.new()
	tela.add_child(sotto)
	if ResourceLoader.exists("res://cinema.gd") or FileAccess.file_exists("res://cinema.gd"):
		var c = load("res://cinema.gd")
		if c is Script:
			costanti = c.get_script_constant_map()
	if costanti.has("CIELO"):
		cielo = _foglio(costanti.CIELO, Rect2(-200, -100, 840, 460))
		globo = _foglio(costanti.PIANETA, Rect2(-300, -300, 600, 600))
		globo.material.set_shader_parameter("disegno", disegni.zebes)
	figura = Node2D.new()
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figura.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	figura.draw.connect(_disegna)
	tela.add_child(figura)
	boss = film.attori.metroid
	va = true
	_scena(0)


func _brano(nome: String, forte: float) -> AudioStreamPlayer:
	for dove in ["recompdata/mods/living-zebes/options/musica/music", "mods/living-zebes/options/musica/music", "assets/music"]:
		var file := qui.path_join("%s/%s.ogg" % [dove, nome])
		if FileAccess.file_exists(file):
			var p := AudioStreamPlayer.new()
			p.stream = AudioStreamOggVorbis.load_from_file(file)
			p.set_meta("forte", forte)
			p.volume_linear = 0.0001
			add_child(p)
			return p
	return null


func _foglio(codice: String, dove: Rect2) -> Polygon2D:
	var s := Polygon2D.new()
	s.polygon = PackedVector2Array([dove.position, Vector2(dove.end.x, dove.position.y), dove.end, Vector2(dove.position.x, dove.end.y)])
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = codice
	s.material = m
	s.visible = false
	sotto.add_child(s)
	return s


func _scena(n: int) -> void:
	scena = n
	nella = 0.0
	suonati = {}
	voce.stop()
	if n == 4 and musica2 != null:
		musica2.play()


func _avanti(delta: float) -> void:
	delta = minf(delta, 0.05)
	tempo += delta
	nella += delta
	if fine >= 0.0:
		fine += delta
	if nella > 0.7 and not suonati.has("voce"):
		suonati.voce = true
		if frasi[scena] != null:
			voce.stream = frasi[scena]
			voce.play()
	# La musica fa posto alla voce, e a meta' film passa al tema di Samus.
	for m in [[musica, scena < 4], [musica2, scena >= 4]]:
		var p: AudioStreamPlayer = m[0]
		if p == null:
			continue
		var a: float = (0.5 if voce.playing else 0.95) if m[1] else 0.0
		if fine >= 0.0 or (scena == SCENE.size() - 1 and nella > tempi[scena] - 1.2):
			a = 0.0
		p.volume_linear = maxf(move_toward(p.volume_linear, a * p.get_meta("forte"), delta * 0.8), 0.0001)
	if nella >= tempi[scena]:
		if scena + 1 < SCENE.size():
			_scena(scena + 1)
		else:
			_finisci()
			return
	if fine >= 0.5:
		_finisci()
		return
	figura.queue_redraw()


func _finisci() -> void:
	if is_instance_valid(ciclo):
		ciclo.process_mode = ciclo.get_meta("prima_del_sipario", Node.PROCESS_MODE_INHERIT)
	boss = null
	va = false
	set_process(false)
	for p in voci:
		if is_instance_valid(p):
			p.queue_free()
	for p in [voce, musica, musica2]:
		if p != null:
			p.queue_free()
	# L'ultimo nero si scioglie sul titolo.
	var velo := ColorRect.new()
	velo.color = Color.BLACK
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.size = get_viewport().get_visible_rect().size
	tela.add_child(velo)
	figura.queue_free()
	sotto.queue_free()
	var t := create_tween()
	t.tween_interval(0.15)
	t.tween_property(velo, "color:a", 0.0, 0.6)
	t.tween_callback(tela.queue_free)
	disegni.clear()
	sagome.clear()


func _input(e: InputEvent) -> void:
	if not va:
		return
	if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed) or (e is InputEventMouseButton and e.pressed):
		if tempo > 0.5 and fine < 0.0:
			fine = 0.0
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- le scene

func _battuta(nome: String, quando: float, suono: String, passo: float, volume := 1.0) -> void:
	if nella >= quando and not suonati.has(nome):
		suonati[nome] = true
		_suona(suono, passo, volume)


func _q(da: float, a: float) -> float:
	return smoothstep(da, a, nella)


func _attore(k: String, c: Vector2, z: float, colore: Color, sagoma := false, da := 0.0) -> void:
	boss = film.attori[k]
	_corpo(c, z, colore, sagoma, da)


func _pezzo(k: String, da: Rect2, c: Vector2, z: float, colore: Color, sagoma := false) -> void:
	figura.draw_texture_rect_region((sagome if sagoma else disegni)[k], Rect2(c, da.size * z), da, colore)


func _tappeto(k: String, dx: float, dy: float, colore: Color, z := 1.0) -> void:
	figura.draw_texture_rect_region(disegni[k], Rect2(-10, -10, 448, 260), Rect2(dx, dy, 448.0 / z, 260.0 / z), colore)


func _lampo(quanto: float, c := Color.WHITE) -> void:
	if quanto > 0.0:
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color(c.r, c.g, c.b, minf(quanto, 1.0)))


func _ombre_ai_lati(forte := 0.14) -> void:
	for k in 24:
		figura.draw_rect(Rect2(-40, -40, 130 - k * 4, 320), Color(0, 0, 0, forte * 0.3))
		figura.draw_rect(Rect2(337 + k * 4, -40, 130, 320), Color(0, 0, 0, forte * 0.3))


func _granelli(quanto: float, t: Color) -> void:
	boss = { tinta = [t.r, t.g, t.b] }
	_polvere(quanto)


func _disegna() -> void:
	if not va:
		return
	var schermo := figura.get_viewport_rect().size
	var s := maxf(schermo.x / 427.0, schermo.y / 240.0)
	base = Transform2D(0.0, Vector2(s, s), 0.0, (schermo - Vector2(427.0, 240.0) * s) * 0.5)
	sotto.transform = base
	if cielo != null:
		cielo.visible = scena in [0, 3, 7]
		globo.visible = scena == 3
	figura.draw_set_transform_matrix(base)
	if not scena in [0, 3, 7] or cielo == null:
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color.BLACK)
	call(SCENE[scena][0], nella / tempi[scena])
	figura.draw_set_transform_matrix(base)
	# Da nero a nero, fra una scena e l'altra; le bande restano.
	var buio := 1.0 - _q(0.0, 0.5)
	buio = maxf(buio, _q(tempi[scena] - 0.45, tempi[scena]))
	if fine >= 0.0:
		buio = maxf(buio, fine / 0.45)
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, clampf(buio, 0.0, 1.0)))
	figura.draw_rect(Rect2(-40, -40, 520, 40 + BANDA), Color.BLACK)
	figura.draw_rect(Rect2(-40, 240 - BANDA, 520, 60), Color.BLACK)
	if frasi[scena] == null and nella > 0.7:
		var frase: String = PAROLE[SCENE[scena][1]][lingua]
		var largo := piccolo.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_parole(piccolo, frase, floorf((427.0 - largo) * 0.5), 230.0, 8, Color(0.86, 0.9, 1.0, _q(0.7, 1.2)))


func _cieli(corsa: float, dove: Vector2) -> void:
	if cielo != null:
		cielo.material.set_shader_parameter("t", tempo)
		cielo.material.set_shader_parameter("forte", 1.0)
		cielo.material.set_shader_parameter("scorre", corsa)
		cielo.material.set_shader_parameter("pianeta", dove)


## Lo spazio, gli asteroidi, e una nave piccola che lo attraversa.
func _spazio(p: float) -> void:
	_cieli(nella * 9.0, Vector2(-160, 260))
	var a := nella * 5.0
	_pezzo("sassolini", Rect2(0, 0, 251, 83), Vector2(-40.0 + a, 40.0 + a * 0.2), 1.0, Color(0.42, 0.40, 0.50))
	_pezzo("sassolini", Rect2(0, 0, 251, 83), Vector2(230.0 + a * 1.3, 118.0 + a * 0.2), 1.0, Color(0.55, 0.5, 0.6))
	var n := Vector2(330.0 - p * 90.0, 176.0 - p * 74.0).round()
	var z := 0.72 - 0.55 * p
	_alone(n + Vector2(56, 34) * z, 26.0 * z + 5.0, Color(0.4, 0.65, 1.0), 0.75)
	_pezzo("retro", Rect2(0, 0, 112, 46), n, z, Color(0.75, 0.75, 0.82))
	_pezzo("sassi", Rect2(0, 0, 241, 121), Vector2(-120.0 + a * 4.2, 70.0 + a * 0.7), 1.6, Color(0.62, 0.52, 0.56))


## La creatura: prima chiusa nel vetro, davanti agli scienziati; poi libera, e viene verso di noi.
func _metroid(_p: float) -> void:
	var taglio: float = minf(3.4, tempi[scena] * 0.45)
	if nella < taglio:
		var z := 1.5 + nella * 0.10
		var c := Vector2(213.0, 120.0) - Vector2(112.0, 98.0) * z
		_pezzo("esame", Rect2(0, 0, 256, 256), c, z, Color(0.36, 0.52, 0.46))
		_alone(Vector2(213.0, 120.0) + (Vector2(112, 78) - Vector2(112, 98)) * z, 46.0, Color(0.35, 1.0, 0.45), 0.55 + 0.25 * sin(nella * 4.0))
		_granelli(0.5, Color(0.6, 1.0, 0.7))
		_ombre_ai_lati()
		return
	# Il raggio beta: di uno ne fa due, di due quattro.
	var q := nella - taglio
	var resta := maxf(tempi[scena] - taglio, 1.0)
	var volta := 0 if q < resta * 0.30 else (1 if q < resta * 0.55 else 2)
	var da: float = [0.0, resta * 0.30, resta * 0.55][volta]
	_battuta("verso%d" % volta, taglio + da + 0.05, "room_ceres_baby_metroid_cry" if volta == 0 else "room_baby_metroid_high_cry", 0.75 - volta * 0.08)
	_tappeto("tourian", q * 9.0, 60.0, Color(0.16, 0.34, 0.22))
	var z: float = [4.2, 3.2, 2.6][volta] + q * 0.12
	var larga: float = 1.0 - pow(1.0 - clampf((q - da) * 2.4, 0.0, 1.0), 3.0)
	var posti := [[Vector2.ZERO], [Vector2(-78, 4), Vector2(78, -4)], [Vector2(-142, 26), Vector2(-50, -30), Vector2(54, 30), Vector2(146, -22)]]
	_alone(Vector2(213, 116), 150.0, Color(0.35, 1.0, 0.42), 0.45 + 0.12 * sin(nella * 5.0))
	for k in posti[volta].size():
		var m: Vector2 = Vector2(213, 116) + posti[volta][k] * larga + Vector2(sin(nella * 1.1 + k * 2.0) * 9.0, sin(nella * 1.9 + k) * 7.0)
		_alone(m, 25.0 * z, Color(0.4, 1.0, 0.5), 0.30)
		_attore("metroid", (m - Vector2(19, 17) * z).round(), z, Color.WHITE, false, float(k) * 0.35)
	_granelli(1.0, Color(0.6, 1.0, 0.7))
	_ombre_ai_lati()
	_lampo(1.0 - (q - da) * 4.0, Color(0.65, 1.0, 0.75))


## I pirati in marcia contro l'allarme, e dietro di loro due occhi.
func _pirati(p: float) -> void:
	var allarme := 0.55 + 0.45 * sin(nella * 3.4)
	_tappeto("tourian", nella * 7.0, 30.0, Color(0.42 + 0.26 * allarme, 0.16, 0.18))
	_alone(Vector2(213, 110), 170.0, Color(1.0, 0.16, 0.12), 0.30 + 0.25 * allarme)
	var su := _q(tempi[scena] * 0.42, tempi[scena] * 0.7)
	if su > 0.0:
		boss = film.attori.cervello
		var z := 3.4
		var c := Vector2(213.0 - 24.0 * z, 118.0 - 27.0 * z + (1.0 - su) * 60.0)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -2)]:
			_corpo(c + o, z, Color(1.0, 0.25, 0.2, 0.8 * su), true, 0.0)
		_corpo(c, z, Color(0.10, 0.04, 0.06, su), false, 0.0)
		boss = { occhi = [[38, 32]], tinta = [1.0, 0.25, 0.2] }
		_occhi(c, z, 1.0, su * (0.8 + 0.2 * sin(nella * 6.0)))
		_battuta("mente", tempi[scena] * 0.45, "enemy_mother_brain_low_cry", 0.9, 0.8)
	figura.draw_rect(Rect2(-40, 203, 520, 60), Color(0.05, 0.01, 0.02))
	for k in 5:
		var x := 372.0 - k * 92.0 - p * 60.0
		var y := 203.0 - 102.0 + absf(sin(nella * 5.2 + k * 1.3)) * -2.0
		_attore("pirata", Vector2(x - 1, y - 1).round(), 2.0, Color(1.0, 0.3, 0.2), true, float(k) * 0.4)
		_attore("pirata", Vector2(x, y).round(), 2.0, Color(0.10, 0.03, 0.05), false, float(k) * 0.4)
	for k in 6:
		_battuta("passo%d" % k, 0.5 + k * 0.6, "enemy_block_crumble", 0.35, 0.35)
	_granelli(0.9, Color(1.0, 0.45, 0.3))
	_ombre_ai_lati()


## Zebes, che riempie lo schermo.
func _pianeta(p: float) -> void:
	_cieli(nella * 6.0, Vector2(213, 128))
	if globo != null:
		var g := 1.15 + 1.25 * p * p * (3.0 - 2.0 * p)
		globo.position = Vector2(225.0, 134.0 + p * 30.0)
		globo.material.set_shader_parameter("t", tempo * 1.6)
		globo.material.set_shader_parameter("forte", 1.0)
		globo.material.set_shader_parameter("grande", g)
	var z := 0.9 - 0.72 * _q(0.4, tempi[scena] - 0.4)
	var n := Vector2(213.0 - 56.0 * z + sin(nella) * 3.0, 150.0 - 34.0 * p - 20.0 * z)
	_alone(n + Vector2(56, 34) * z, 30.0 * z + 4.0, Color(0.4, 0.65, 1.0), 0.8)
	_pezzo("retro", Rect2(0, 0, 112, 46), n, z, Color(0.9, 0.9, 0.95))


## Pioggia, roccia, fuoco: tre sguardi veloci.
func _mondo(_p: float) -> void:
	var terzo: float = tempi[scena] / 3.0
	var k := mini(int(nella / terzo), 2)
	var q := nella - k * terzo
	if k == 0:
		var l := maxf(1.0 - absf(q - 1.0) * 6.0, 0.0) + maxf(1.0 - absf(q - 1.25) * 9.0, 0.0) * 0.7
		_battuta("tuono", 1.0, "enemy_heavy_rumble", 0.6)
		_tappeto("cielo", q * 5.0, 1500.0 + q * 12.0, Color(0.55 + l, 0.60 + l, 0.85 + l))
		var z := 1.6
		_pezzo("nave", Rect2(0, 0, 112, 46), Vector2(213.0 - 56.0 * z, 62.0 + q * 16.0), z, Color(0.16 + l * 0.5, 0.17 + l * 0.5, 0.26 + l * 0.5))
		_alone(Vector2(213.0, 62.0 + q * 16.0 + 30.0 * z * 0.7), 22.0, Color(0.25, 1.0, 0.45), 0.35)
		for b in braci.size():
			for j in 3:
				var g = braci[b]
				var y := fposmod(g[1] + tempo * (330.0 + g[2] * 9.0) + j * 83.0, 262.0) - 14.0
				var x := fposmod(g[0] + j * 147.0 + y * 0.16, 436.0) - 4.0
				figura.draw_rect(Rect2(floorf(x), floorf(y), 1, 7 + j * 2), Color(0.75, 0.82, 1.0, 0.20 + 0.14 * j))
		_lampo(l * 0.22)
	elif k == 1:
		_tappeto("brinstar", 40.0 + q * 34.0, 40.0, Color(0.42, 0.62, 0.46))
		_alone(Vector2(250, 90), 150.0, Color(0.45, 1.0, 0.5), 0.26)
		figura.draw_rect(Rect2(-40, 200, 520, 60), Color(0.02, 0.05, 0.03))
		for j in 3:
			var salto := absf(sin(q * 2.6 + j * 1.1))
			var c := Vector2(96.0 + j * 112.0 - q * 20.0, 200.0 - 50.0 - salto * (46.0 + j * 12.0)).round()
			_attore("cavalletta", c + Vector2(-1, -1), 2.0, Color(0.6, 1.0, 0.55), true)
			_attore("cavalletta", c, 2.0, Color(0.16, 0.24, 0.17))
		_granelli(1.0, Color(0.7, 1.0, 0.6))
	else:
		_battuta("lava", terzo * 2.0 + 0.1, "enemy_lavaquake", 0.8, 0.8)
		_tappeto("norfair", 20.0 + q * 26.0, 20.0, Color(0.95, 0.42, 0.26))
		for j in 9:
			figura.draw_rect(Rect2(-40, 214 - j * 9 - sin(nella * 3.0) * 3.0, 520, 140), Color(1.0, 0.32, 0.06, 0.10))
		for j in 2:
			var c := Vector2(420.0 - q * (70.0 + j * 40.0), 84.0 + j * 46.0 + sin(nella * 3.0 + j) * 8.0).round()
			_attore("falena", c + Vector2(-1, 0), 2.0, Color(1.0, 0.55, 0.2), true)
			_attore("falena", c, 2.0, Color(0.24, 0.09, 0.07))
		_granelli(1.2, Color(1.0, 0.55, 0.2))
	_ombre_ai_lati()
	_lampo(0.0 if k == 0 else (1.0 - q * 6.0) * 0.5)


## Lei, di spalle alla luce: dagli stivali al casco.
func _cacciatrice(p: float) -> void:
	var g := p * p * (3.0 - 2.0 * p)
	var z := 4.4 - 1.2 * g
	var c := Vector2(213.0 - 28.0 * z, lerpf(214.0 - 120.0 * z, 44.0, g))
	_tappeto("maridia", 90.0 + nella * 6.0, 160.0 + (1.0 - g) * 60.0, Color(0.16, 0.24, 0.36))
	for k in 5:
		_alone(Vector2(213, 116), 60.0 + k * 34.0, Color(0.35, 0.65, 1.0), 0.16)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(2, -1)]:
		_pezzo("samus", Rect2(0, 0, 56, 120), c + o, z, Color(0.55, 0.85, 1.0, 0.8), true)
	var l := 0.05 + 0.20 * _q(tempi[scena] * 0.6, tempi[scena] * 0.95)
	_pezzo("samus", Rect2(0, 0, 56, 120), c, z, Color(l, l, l * 1.15))
	for k in 4:
		_battuta("passo%d" % k, 0.6 + k * 0.85, "room_mother_brain_footstep", 1.3, 0.4)
	_granelli(1.0, Color(0.6, 0.85, 1.0))
	_ombre_ai_lati(0.10)


## Il buio, e uno dopo l'altro gli occhi di chi si sveglia.
func _luci(_p: float) -> void:
	_tappeto("norfair", nella * 4.0, 40.0, Color(0.05, 0.06, 0.09))
	var posti := [Vector2(150, 62), Vector2(286, 84), Vector2(58, 128), Vector2(330, 150), Vector2(196, 124), Vector2(112, 176)]
	for k in film.occhi.size():
		var quando: float = 0.7 + k * 0.55
		var a := _q(quando, quando + 0.18)
		if a <= 0.0:
			continue
		_battuta("occhio%d" % k, quando, "enemy_block_crumble", 0.5 + k * 0.05, 0.5)
		var o = film.occhi[k]
		var mezzo := Vector2.ZERO
		for e in o.p:
			mezzo += Vector2(e[0], e[1]) / o.p.size()
		boss = { occhi = o.p, tinta = o.t }
		var z := 1.6 + 0.12 * nella
		_occhi(posti[k] - mezzo * z, z, a * (1.0 - (1.0 if absf(fmod(nella + k * 0.7, 2.6) - 2.0) < 0.05 else 0.0)), a * 0.85)
	_granelli(0.5, Color(0.8, 0.5, 0.4))


## Il casco, il visore che si accende. Poi la nave parte, e resta il suo segno.
func _ritratto(_p: float) -> void:
	var via: float = tempi[scena] - 3.2
	if nella < via:
		if cielo != null:
			cielo.visible = false
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color.BLACK)
		var z := 1.35 + nella * 0.045
		var acceso := _q(0.5, 1.6)
		var c := Vector2(213.0, 118.0) - Vector2(128.0, 114.0) * z
		_pezzo("ritratto", Rect2(0, 0, 256, 256), c, z, Color(0.10 + 0.95 * acceso, 0.10 + 0.95 * acceso, 0.10 + 0.95 * acceso))
		_alone(c + Vector2(122, 114) * z, 40.0, Color(0.2, 1.0, 0.85), 0.40 * acceso * (0.8 + 0.2 * sin(nella * 3.0)))
		_granelli(0.5 * acceso, Color(0.5, 1.0, 0.9))
		return
	var q := nella - via
	_battuta("parte", via, "enemy_heavy_rumble", 1.0)
	if q < 1.1:
		_cieli(nella * 60.0, Vector2(-200, 300))
		var z := 0.3 + pow(q / 1.1, 3.0) * 9.0
		var n := Vector2(213, 118) - Vector2(56, 23) * z
		_alone(Vector2(213, 118), 30.0 * z + 10.0, Color(0.4, 0.8, 1.0), 0.6)
		_pezzo("nave", Rect2(0, 0, 112, 46), n, z, Color.WHITE)
		_lampo((q - 0.85) * 4.0)
		return
	if cielo != null:
		cielo.visible = false
	var r := q - 1.1
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color.BLACK)
	_alone(Vector2(213, 120), 96.0, Color(1.0, 0.55, 0.2), 0.45)
	_pezzo("logo", Rect2(0, 0, 256, 256), Vector2(213.0 - 132.0 * 1.15, 120.0 - 128.0 * 1.15), 1.15, Color.WHITE)
	var riflesso := -80.0 + r * 330.0
	for k in 5:
		figura.draw_rect(Rect2(213.0 + riflesso - 60.0 + k * 3, 40, 2, 160), Color(1, 1, 1, 0.07))
	_lampo(1.0 - r * 2.2)
