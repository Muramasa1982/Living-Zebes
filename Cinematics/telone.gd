extends Node
## La base comune delle scene: disegni, lettere, suoni, e il gioco che aspetta. La usano sipario.gd (i boss) e apertura.gd (il filmato).
## Il gioco sta fermo mentre va, e riprende dal punto esatto in cui era: lo scontro non cambia. Si salta con un tasto qualunque.
## Per spegnerlo: un file vuoto di nome "senza-boss.txt" accanto al gioco.

const DURA := 12.0
const BANDA := 26.0
var qui := ""
var dati := {}
var indice := {}
var caricato := false
var filo := -1
var visto = null
var calma := 0
var attesa := 0
var dove := Vector2.ZERO
var boss = null
var tempo := 0.0
var salta := -1.0
var tela: CanvasLayer
var figura: Node2D
var ciclo: Node
var disegni := {}
var sagome := {}
var fatti := {}
var voci: Array[AudioStreamPlayer] = []
var forza := 1.0
var braci := []
var titolo: FontFile
var piccolo: FontFile
const LINGUE := ["italian", "english", "french", "spanish", "brazilian_portuguese"]
var lingua := 0
var musiche := []
var caso := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 950
	qui = OS.get_executable_path().get_base_dir()
	var letto = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("boss/boss.json")))
	if not (letto is Dictionary) or FileAccess.file_exists(qui.path_join("senza-boss.txt")):
		set_process(false)
		return
	for k in letto:
		dati[letto[k].room] = letto[k]
	filo = WorkerThreadPool.add_task(_leggi)


## L'elenco dei disegni e' lungo: si legge da parte, mentre il gioco parte.
func _leggi() -> void:
	var tutti = JSON.parse_string(FileAccess.get_file_as_string(qui.path_join("assets/pictures.json")))
	var trovati := {}
	if tutti is Dictionary:
		var p: Dictionary = tutti.get("pictures", tutti)
		for r in dati:
			var b = dati[r]
			for nome in [b.sfondo] + _nomi(b):
				if p.has(nome):
					trovati[nome] = p[nome]
	_letto.call_deferred(trovati)


func _nomi(b) -> Array:
	var o := []
	for strato in b.lay:
		for f in strato:
			if f[0] != "" and not o.has(f[0]):
				o.append(f[0])
	return o


func _letto(trovati: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(filo)
	indice = trovati
	caricato = true


func _immagine(nome: String) -> Image:
	if not indice.has(nome):
		return null
	var voce = indice[nome]
	var file := qui.path_join("assets/pictures/%s/%s.png" % [String(voce.id).left(2), voce.id])
	var i := Image.new()
	if not FileAccess.file_exists(file) or i.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) != OK:
		return null
	i.convert(Image.FORMAT_RGBA8)
	var giro := int(voce.get("turn", 0))
	if giro & 4:
		i.rotate_90(CLOCKWISE)
		i.flip_x()
	if giro & 1:
		i.flip_x()
	if giro & 2:
		i.flip_y()
	return i


func _process(delta: float) -> void:
	if boss != null:
		_va(delta)
		return
	if not caricato:
		return
	var gioco := get_tree().root.get_node_or_null("GameLoop/Picture")
	if gioco == null:
		return
	var stanza: Node2D = null
	var quante := 0
	for modo in gioco.get_children():
		for n in modo.get_children():
			if n is Node2D and n.scene_file_path.begins_with("rooms/"):
				quante += 1
				if dati.has(n.scene_file_path):
					stanza = n
	if stanza == null:
		visto = null
		calma = 0
		attesa = 0
		return
	if is_instance_valid(visto) and visto == stanza:
		return
	var b = dati[stanza.scene_file_path]
	var velo := gioco.get_node_or_null("ScreenDarkness/Cover")
	# Chi e' gia' stato battuto non c'e' piu'. E finche' si passa la porta si aspetta.
	if not stanza.has_node(b.node) or not stanza.has_node("Samus") or quante != 1 or (velo != null and velo.visible and velo.color.a > 0.02):
		calma = 0
		return
	if b.has("aspetta") and stanza.has_node(b.aspetta):
		calma = 0
		return
	# La porta fa scorrere la vista: si comincia quando si ferma, o comunque dopo poco.
	var corre := stanza.position.distance_to(dove) > 3.4
	dove = stanza.position
	attesa += 1
	calma = 0 if corre else calma + 1
	if calma < 14 and attesa < 50:
		return
	visto = stanza
	_apre(b)


func _apre(b) -> void:
	disegni.clear()
	sagome.clear()
	for nome in [b.sfondo] + _nomi(b):
		var i := _immagine(nome)
		if i == null:
			if nome != b.sfondo:
				return
			continue
		disegni[nome] = ImageTexture.create_from_image(i)
		if nome != b.sfondo:
			var s: Image = i.duplicate()
			s.adjust_bcs(1000.0, 1.0, 0.0)
			sagome[nome] = ImageTexture.create_from_image(s)
	ciclo = get_tree().root.get_node_or_null("GameLoop")
	if ciclo == null:
		return
	boss = b
	tempo = 0.0
	salta = -1.0
	fatti = {}
	caso.seed = hash(b.node)
	braci.clear()
	for k in 46:
		braci.append([caso.randf() * 440.0, caso.randf() * 240.0, 4.0 + caso.randf() * 13.0, caso.randf() * TAU, 0.25 + caso.randf() * 0.75])
	lingua = _lingua()
	titolo = _lettere("cut_25")
	piccolo = _lettere("cut_25")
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
	figura = Node2D.new()
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figura.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	figura.draw.connect(_disegna)
	tela.add_child(figura)
	add_child(tela)


## Le scelte del giocatore: accanto al gioco se lo avvia il suo programma, altrimenti nella cartella dell'utente.
func _lingua() -> int:
	for dove in [qui.path_join("recompdata"), qui, OS.get_user_data_dir()]:
		var file: String = dove.path_join("options.json")
		if FileAccess.file_exists(file):
			var scelte = JSON.parse_string(FileAccess.get_file_as_string(file))
			if scelte is Dictionary:
				var l := str(scelte.get("Settings", {}).get("TextSettings:Language", ""))
				if l != "":
					return maxi(LINGUE.find(l), 1) if l != "italian" else 0
	return maxi(["it", "en", "fr", "es", "pt"].find(OS.get_locale_language()), 1) if OS.get_locale_language() != "it" else 0


func _lettere(nome: String) -> FontFile:
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes(qui.path_join("assets/lettering/%s.ttf" % nome))
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.hinting = TextServer.HINTING_NONE
	return f


func _suona(nome: String, passo: float, volume := 1.0) -> void:
	var file := qui.path_join("assets/sounds/%s.ogg" % nome)
	if not FileAccess.file_exists(file):
		return
	var p := AudioStreamPlayer.new()
	p.stream = AudioStreamOggVorbis.load_from_file(file)
	p.pitch_scale = passo
	p.volume_linear = forza * volume
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	voci.append(p)


func _una_volta(nome: String, quando: float) -> bool:
	if tempo < quando or fatti.has(nome):
		return false
	fatti[nome] = true
	return true


func _va(delta: float) -> void:
	tempo += minf(delta, 0.05)
	if salta >= 0.0:
		salta += delta
	if salta < 0.0:
		if _una_volta("occhi", 1.2):
			_suona("enemy_heavy_rumble", 0.7, 0.7)
		if _una_volta("lampo", 3.0):
			_suona("enemy_block_crumble", 0.45, 0.8)
		if _una_volta("verso", 6.9):
			for s in boss.suono:
				_suona(s[0], s[1])
		if _una_volta("nome", 7.7):
			_suona("enemy_block_crumble", 0.6)
	if tempo >= DURA or salta >= 0.35 or not is_instance_valid(ciclo):
		_chiude()
		return
	figura.queue_redraw()


func _chiude() -> void:
	if is_instance_valid(ciclo):
		ciclo.process_mode = ciclo.get_meta("prima_del_sipario", Node.PROCESS_MODE_INHERIT)
	for m in musiche:
		if is_instance_valid(m[0]):
			m[0].process_mode = m[1]
	musiche.clear()
	for p in voci:
		if is_instance_valid(p) and salta >= 0.0:
			p.queue_free()
	voci.clear()
	tela.queue_free()
	boss = null
	disegni.clear()
	sagome.clear()


func _input(e: InputEvent) -> void:
	if boss == null:
		return
	if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed) or (e is InputEventMouseButton and e.pressed):
		if tempo > 0.7 and salta < 0.0:
			salta = 0.0
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- il disegno

func _curva(da: float, a: float) -> float:
	return smoothstep(da, a, tempo)


## La figura del boss a questo istante, ferma o viva, in un colore solo o nei suoi.
func _corpo(dove: Vector2, scala: float, colore: Color, sagoma: bool, da := 0.0) -> void:
	figura.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(scala, scala), 0.0, dove))
	for strato in boss.lay:
		var giro := 0.0
		for f in strato:
			giro += f[7]
		var ora := fmod(maxf(tempo - da, 0.0) * 60.0, maxf(giro, 1.0))
		for f in strato:
			ora -= f[7]
			if ora < 0.0:
				var d: Texture2D = null if f[0] == "" else (sagome if sagoma else disegni).get(f[0])
				if d != null:
					figura.draw_texture_rect_region(d, Rect2(f[5], f[6], f[3], f[4]), Rect2(f[1], f[2], f[3], f[4]), colore)
				break
	figura.draw_set_transform_matrix(base)

var base := Transform2D.IDENTITY


func _sfondo(dx: float, luce: float) -> void:
	var d: Texture2D = disegni.get(boss.sfondo)
	var c := Color(boss.fondo[0], boss.fondo[1], boss.fondo[2])
	if d != null:
		figura.draw_texture_rect_region(d, Rect2(0, 0, 428, 240), Rect2(dx, 20, 428, 240), Color(luce * (0.35 + c.r), luce * (0.35 + c.g), luce * (0.35 + c.b)))
	# Piu' scuro ai lati e in basso, a gradini.
	for k in 6:
		var a := 0.13
		figura.draw_rect(Rect2(0, 0, 60 - k * 10, 240), Color(0, 0, 0, a))
		figura.draw_rect(Rect2(368 + k * 10, 0, 60 - k * 10, 240), Color(0, 0, 0, a))
		figura.draw_rect(Rect2(0, 240 - (74 - k * 9), 428, 74 - k * 9), Color(0, 0, 0, a))


func _alone(c: Vector2, raggio: float, colore: Color, quanto: float) -> void:
	for k in 16:
		var f := 1.0 - k / 16.5
		figura.draw_circle(c, raggio * f * (0.35 + 0.65 * f) * 1.15, Color(colore.r, colore.g, colore.b, quanto * 0.055))


func _occhi(dove: Vector2, scala: float, aperti: float, quanto: float) -> void:
	var t := Color(boss.tinta[0], boss.tinta[1], boss.tinta[2])
	for o in boss.occhi:
		var c: Vector2 = (dove + Vector2(o[0] + 0.5, o[1] + 0.5) * scala).floor()
		_alone(c, 7.0 * scala, t, quanto * 0.55)
		var alto := maxf(roundf(scala * 1.6 * aperti), 1.0)
		var largo := roundf(scala * 2.4)
		figura.draw_rect(Rect2(c.x - largo, c.y - alto * 0.5, largo * 2.0, alto), Color(t.r, t.g, t.b, quanto))
		figura.draw_rect(Rect2(c.x - largo * 0.4, c.y - alto * 0.25, largo * 0.8, maxf(alto * 0.5, 1.0)), Color(1, 1, 1, quanto))
		var lungo := 26.0 * scala * 0.5 * quanto
		figura.draw_rect(Rect2(c.x - lungo, c.y, lungo * 2.0, 1), Color(t.r, t.g, t.b, 0.35 * quanto))


func _polvere(quanto: float) -> void:
	var t := Color(boss.tinta[0], boss.tinta[1], boss.tinta[2])
	for b in braci:
		var x := fposmod(b[0] + sin(tempo * 0.7 + b[3]) * 9.0 + tempo * 6.0, 436.0) - 4.0
		var y := fposmod(b[1] - tempo * b[2], 244.0) - 2.0
		var a: float = quanto * b[4] * (0.55 + 0.45 * sin(tempo * 2.3 + b[3] * 3.0))
		figura.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), Color(t.r, t.g, t.b, a))


func _parole(f: FontFile, s: String, x: float, y: float, corpo: int, colore: Color) -> void:
	# Nel carattere del gioco manca l'apostrofo: lo mettiamo noi, a pixel.
	var pezzi := s.split("'")
	var u := corpo / 8.0
	for i in pezzi.size():
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(2, 2)]:
			figura.draw_string(f, Vector2(x, y) + o, pezzi[i], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, Color(0, 0, 0, colore.a))
		figura.draw_string(f, Vector2(x, y), pezzi[i], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, colore)
		x += f.get_string_size(pezzi[i], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		if i < pezzi.size() - 1:
			figura.draw_rect(Rect2(x, y - 8.0 * u, 3.0 * u, 4.0 * u), Color(0, 0, 0, colore.a))
			figura.draw_rect(Rect2(x + u, y - 7.0 * u, u, 2.0 * u), colore)
			x += 4.0 * u


func _disegna() -> void:
	if boss == null:
		return
	var schermo := figura.get_viewport_rect().size
	var s := maxf(schermo.x / 427.0, schermo.y / 240.0)
	var scossa := 0.0
	if tempo > 6.9 and tempo < 8.6:
		scossa = 2.6 * (1.0 - (tempo - 6.9) / 1.7)
	elif tempo > 3.0 and tempo < 3.4:
		scossa = 1.4
	var trema := Vector2(roundf(sin(tempo * 71.0) * scossa), roundf(sin(tempo * 93.0 + 1.0) * scossa))
	base = Transform2D(0.0, Vector2(s, s), 0.0, (schermo - Vector2(427.0, 240.0) * s) * 0.5)
	figura.draw_set_transform_matrix(base)
	# Alla fine, o saltando, resta solo il nero, che si scioglie sul gioco.
	if tempo > DURA - 0.62 or salta >= 0.0:
		var nero := 1.0 - _curva(DURA - 0.55, DURA)
		if salta >= 0.0:
			nero = 1.0 - salta / 0.35
		figura.modulate.a = 1.0
		figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, clampf(nero, 0.0, 1.0)))
		return
	# Quanto si vede ancora del gioco: nulla dopo mezzo secondo, e torna alla fine.
	var velo := _curva(0.0, 0.5) * (1.0 - _curva(DURA - 0.55, DURA))
	if salta >= 0.0:
		velo *= 1.0 - salta / 0.35
	figura.modulate.a = 1.0
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, velo))
	figura.modulate.a = clampf(velo * 1.0, 0.0, 1.0)
	var ombra: bool = boss.get("ombra", false)
	var t := Color(boss.tinta[0], boss.tinta[1], boss.tinta[2])
	base = base * Transform2D(0.0, trema)
	figura.draw_set_transform_matrix(base)
	var vicino := Vector2(boss.vicino[0], boss.vicino[1])
	var piena: float = boss.scala
	if tempo < 3.0:
		# Buio. Due occhi si aprono, e si chiudono un momento.
		_sfondo(tempo * 5.0, 0.16 * _curva(0.6, 2.4))
		var apre := _curva(1.2, 1.45) * (1.0 - _curva(2.25, 2.32)) + _curva(2.4, 2.5)
		if tempo > 1.2:
			var z := piena * 2.0
			var c := Vector2(214, 112) - vicino * z
			_occhi(c, z, apre, clampf(apre, 0.0, 1.0))
		_polvere(0.5)
	elif tempo < 6.2:
		# Da vicino: prima un lampo ne mostra solo l'orlo, poi la luce sale piano.
		var p := (tempo - 3.0) / 3.2
		var z := piena * 2.0 + 0.35 * p * piena
		var lampo := maxf(1.0 - (tempo - 3.0) * 4.0, 0.0) + maxf(1.0 - absf(tempo - 3.32) * 9.0, 0.0) * 0.8
		var c := Vector2(224.0 - 16.0 * p, 112.0 + 5.0 * p) - vicino * z
		_sfondo(24.0 + p * 34.0, 0.42 + 0.5 * lampo)
		_alone(Vector2(214, 112), 150.0, t, 0.16 + 0.3 * lampo)
		for o in [Vector2(-1, 0), Vector2(1, -1), Vector2(0, -2)]:
			_corpo(c + o, z, Color(t.r, t.g, t.b, 0.55 + 0.45 * lampo), true, DURA)
		var l := (0.05 if ombra else 0.10 + 0.52 * _curva(3.7, 5.6)) + 0.25 * lampo
		_corpo(c, z, Color(l + 0.03 * t.r, l + 0.03 * t.g, l + 0.03 * t.b), false, DURA)
		_occhi(c, z, 1.0, 0.65 + 0.2 * sin(tempo * 5.0))
		_polvere(0.9)
		if lampo > 0.0:
			figura.draw_rect(Rect2(-40, -40, 520, 320), Color(1, 1, 1, minf(lampo * 0.35, 0.35)))
	else:
		# Tutto intero, e il suo nome.
		var p := (tempo - 6.2) / 5.8
		var entra := 1.0 - pow(1.0 - clampf((tempo - 6.2) / 0.9, 0.0, 1.0), 3.0)
		var z := piena + 0.10 * p * piena
		var misura := Vector2(boss.w, boss.h) * z
		var c := Vector2(296.0, 116.0) - misura * 0.5
		if boss.stile == "sale" or boss.get("terra", false):
			c.y = 240.0 - BANDA + 1.0 - misura.y
		match String(boss.stile):
			"sale": c.y += (1.0 - entra) * 190.0
			"cala": c.y -= (1.0 - entra) * 190.0
			"destra": c.x += (1.0 - entra) * 230.0
		var pieno := 1.0
		if boss.stile == "spettro":
			pieno = clampf(entra * 1.2 - 0.2 * absf(sin(tempo * 23.0)) * (1.0 - _curva(6.9, 7.6)), 0.0, 1.0)
			c.y += sin(tempo * 1.7) * 4.0
		elif boss.stile != "sale" and not boss.get("terra", false):
			c.y += sin(tempo * 1.9) * 2.0
		_sfondo(70.0 + p * 40.0, 0.95 + 0.25 * maxf(1.0 - (tempo - 6.2) * 3.0, 0.0))
		_alone(Vector2(296, 112), 128.0, t, 0.34)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
			_corpo(c + o, z, Color(t.r, t.g, t.b, 0.65 * pieno), true, 6.2)
		var l := 0.08 if ombra else 0.96
		_corpo(c, z, Color(l, l, l, pieno), false, 6.2)
		if ombra:
			_occhi(c, z, 1.0, 0.75 + 0.12 * sin(tempo * 5.0))
		_polvere(1.0)
		if tempo > 7.7:
			var batte := maxf(1.0 - (tempo - 7.7) * 5.0, 0.0)
			var nome: String = boss.nome[lingua]
			var grande := 32 if nome.length() <= 9 else 24
			var x := 22.0 - batte * 60.0
			var y := 178.0
			if nome.length() > 9 and nome.contains(" "):
				var pezzi := nome.split(" ")
				_parole(titolo, pezzi[0], x, y - 26.0, grande, Color(1, 1, 1))
				nome = pezzi[1]
			_parole(titolo, nome, x, y, grande, Color(1, 1, 1).lerp(t, 0.12))
			var riga := 150.0 * _curva(7.85, 8.5)
			figura.draw_rect(Rect2(22, y + 6, riga, 2), Color(t.r, t.g, t.b))
			figura.draw_rect(Rect2(22, y + 8, riga, 1), Color(0, 0, 0, 0.6))
			var sotto: String = boss.sotto[lingua]
			var quante := int(clampf((tempo - 8.3) * 26.0, 0.0, sotto.length()))
			if quante > 0:
				_parole(piccolo, sotto.left(quante), 22.0, y + 22.0, 8, Color(0.86, 0.9, 1.0))
			if batte > 0.0:
				figura.draw_rect(Rect2(-40, -40, 520, 320), Color(1, 1, 1, batte * 0.3))
		if tempo < 6.45:
			figura.draw_rect(Rect2(-40, -40, 520, 320), Color(t.r, t.g, t.b, 1.0 - (tempo - 6.2) * 4.0))
	# Si chiude nel nero, e il gioco ricompare fra le bande che si aprono.
	figura.draw_set_transform_matrix(base * Transform2D(0.0, -trema))
	figura.draw_rect(Rect2(-40, -40, 520, 320), Color(0, 0, 0, _curva(10.7, 11.35)))
	var b := BANDA * _curva(0.0, 0.45)
	figura.draw_rect(Rect2(-40, -40, 520, 40 + b), Color.BLACK)
	figura.draw_rect(Rect2(-40, 240 - b, 520, 60), Color.BLACK)
