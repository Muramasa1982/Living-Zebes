extends "res://colonia.gd"
## La fine di Zebes, con la stessa cura del volo e della colonia: il pianeta che cede, e l'astronave che esce dalla sua vampa.
## Si vede e basta: tempi, musica e testi restano quelli. La chiama cinema.gd.

var vicino := false
const NAVE := Rect2(0, 0, 112, 46)


func _process(delta: float) -> void:
	if not s.is_empty() and (not is_instance_valid(s.quadro) or not is_instance_valid(s.pavimento)):
		if s.has("nave") and is_instance_valid(s.nave):
			s.nave.queue_free()
		s = {}
	if s.is_empty():
		cerca -= 1
		if cerca > 0:
			return
		cerca = 1 if s.is_empty() and vicino else 3
		var gioco := get_tree().root.get_node_or_null("GameLoop/Picture")
		if gioco == null:
			return
		for modo in gioco.get_children():
			vicino = modo.has_node("Picture/SpritesOverFloor")
			if vicino and modo.has_node("Picture/Floor") and not modo.has_meta("finale_visto"):
				var quadro := modo.get_node("Picture")
				if _attore(quadro, "exploding_planet") != null:
					modo.set_meta("finale_visto", true)
					_monta_fine(quadro)
		return
	s.t += delta
	_fine(delta)
	if not s.is_empty():
		_pezzi(delta)
		s.disegna.queue_redraw()


func _attore(quadro: Node, nome: String) -> Node2D:
	for g in ["Sprites", "SpritesOverFloor"]:
		var n := quadro.get_node_or_null(g + "/" + nome) as Node2D
		if n != null:
			return n
	return null


func _monta_fine(quadro: Node) -> void:
	_monta(quadro, quadro.get_node("Floor"), false)
	# Il disegno di Zebes e' quello che il gioco ha gia' in mano, prima di mostrarlo minuscolo.
	var foglio: Texture2D = cinema._disegno(s.pavimento)
	if foglio == null:
		_smonta()
		return
	s.zebes = load("res://zebes.gd").new()
	s.zebes.name = "Zebes"
	s.zebes.prepara(cinema.COMUNE, foglio)
	# Sopra al bianco del gioco, sotto alla sua dissolvenza: quel bianco era vuoto, adesso ci siamo dentro.
	s.vetrina = CanvasLayer.new()
	s.vetrina.name = "ZebesVetrina"
	s.vetrina.layer = 4
	s.vetrina.follow_viewport_enabled = true
	quadro.get_parent().add_child(s.vetrina)
	s.vetrina.add_child(s.zebes)
	s.bianco = quadro.get_parent().get_node_or_null("White")
	s.fase = 0
	s.centro = Vector2(128, 112)
	for nome in ["cielo", "scia", "vampa", "disegna", "obiettivo"]:
		s[nome].visible = false


func _smonta() -> void:
	if s.has("nave") and is_instance_valid(s.nave):
		s.nave.smonta()
	if s.get("bianco") != null and is_instance_valid(s.bianco) and s.has("bianco_era"):
		s.bianco.layer = s.bianco_era
	if s.has("pavimento") and is_instance_valid(s.pavimento):
		s.pavimento.self_modulate.a = 1.0
	if s.has("sprites") and is_instance_valid(s.sprites):
		for n in s.sprites.get_children():
			if n is CanvasItem:
				n.modulate.a = 1.0
	for nome in ["cielo", "vampa", "scia", "disegna", "obiettivo", "riflesso", "vetrina", "sfondo"]:
		if s.has(nome) and is_instance_valid(s[nome]):
			s[nome].queue_free()
	s = {}


## Sopra o sotto, senza toccare l'ordine dei disegni del gioco.
func _dietro_a(nodo: Node, a: Node) -> void:
	if nodo.get_index() > a.get_index():
		s.quadro.move_child(nodo, a.get_index())
	elif nodo.get_index() < a.get_index() - 1:
		s.quadro.move_child(nodo, a.get_index() - 1)


func _fine(delta: float) -> void:
	var quadro: Node = s.quadro
	var piano: Node2D = s.pavimento
	var fondo := quadro.get_node("Backdrop") as CanvasItem
	var colore: Color = fondo.get("Color") if fondo.get("Color") != null else fondo.get("color")
	var nero := colore.r + colore.g + colore.b < 0.03
	var pianeta := _attore(quadro, "exploding_planet")
	var resto := _attore(quadro, "explosion_afterglow")
	var scoppio := quadro.get_node_or_null("Explosion") as CanvasItem
	var acceso := scoppio != null and scoppio.visible
	s.vetrina.transform = quadro.transform
	var prima: int = s.fase
	if s.fase == 0 and (acceso or _attore(quadro, "explosion_silhouette") != null):
		s.fase = 1
	elif s.fase == 1 and not acceso and resto != null:
		s.fase = 2
	elif s.fase == 2 and resto != null and piano.visible and nero:
		s.fase = 3
	if s.fase != prima:
		s.t = 0.0
	# Chi salta il finale non se la porta dietro.
	if pianeta == null and resto == null and not acceso and _attore(quadro, "explosion_silhouette") == null:
		_smonta()
		return
	s.zebes.passo(delta, s.fase, s.t)
	if s.fase < 3:
		return
	if not s.has("sfondo"):
		_comincia_il_volo()
	# L'astronave viene fuori dalla vampa: dietro, quel che resta di Zebes.
	if s.cambio > 0:
		s.cambio -= 1
		if s.cambio == 0:
			s.vetrina.visible = false
	var posto := _posto()
	var scala := posto.get_scale().x
	if scala > 7.4 or not piano.visible or resto == null:
		_smonta()
		return
	s.centro = resto.position
	s.zebes.mezzo = Vector2(128, 112).lerp(s.centro, smoothstep(0.3, 3.0, s.t))
	# Prima un'ombra nella luce, poi lei.
	piano.self_modulate.a = smoothstep(0.7, 2.3, s.t)
	for n in s.sprites.get_children():
		if n is CanvasItem and n.name != &"animal_escape":
			n.modulate.a = smoothstep(2.2, 5.0, s.t)
	# All'inizio la vampa la scuote; poi ne esce, e prende il largo.
	var sballottata := 1.5 * (1.0 - smoothstep(2.0, 6.5, s.t)) + 0.25
	s.nave.colore = 0.55 * (1.0 - smoothstep(2.5, 6.0, s.t))
	s.nave.fuga = s.zebes.mezzo
	posto = s.nave.passo(delta, scala < 5.0, 1.15 + 0.5 * smoothstep(5.0, 8.0, s.t), sballottata, smoothstep(0.9, 2.6, s.t))
	var punto := posto * Vector2(56.0, 30.0)
	_motori(punto, scala * 0.42, scala < 5.0, 0.62 * smoothstep(1.5, 3.2, s.t), 1.4)
	if not s.has("riflesso"):
		var foglio: Texture2D = cinema._disegno(piano)
		if foglio != null:
			var ritaglio := ImageTexture.create_from_image(foglio.get_image().get_region(Rect2i(NAVE)))
			s.riflesso = _addosso("FineRiflesso", RIFLESSO, piano, ritaglio, NAVE, Vector2.ZERO)
	else:
		var verso: Vector2 = posto.affine_inverse().basis_xform(s.centro - punto)
		s.riflesso.material.set_shader_parameter("verso", verso.normalized() if verso.length() > 0.01 else Vector2.DOWN)
		# Prima l'oro della vampa, poi il rosa di quel che resta.
		var c := Color(1.0, 0.62, 0.28).lerp(Color(1.0, 0.50, 0.58), smoothstep(2.5, 6.0, s.t))
		s.riflesso.material.set_shader_parameter("colore", Vector3(c.r, c.g, c.b))
		s.riflesso.material.set_shader_parameter("quanto", smoothstep(1.2, 3.0, s.t) * (1.0 - smoothstep(3.0, 6.0, scala)) * 0.80)
	# Se gli animali si sono salvati, la loro navicella lascia una scia tutta sua.
	var amici := _attore(quadro, "animal_escape")
	if amici != null and amici.visible:
		var ora := amici.position
		var dov_era: Vector2 = s.get("amici", ora)
		s.amici = ora
		if ora.distance_to(dov_era) > 0.01 and s.t > s.get("sbuffo", 0.0):
			s.sbuffo = s.t + 0.05
			_scheggia(ora + Vector2(s.caso.randf_range(-1.0, 1.0), s.caso.randf_range(-1.0, 1.0)), (dov_era - ora).normalized() * 5.0, 1.1, 0, 1.0)
	for nome in ["disegna", "scia"]:
		_dietro_a(s[nome], piano)
	s.nave.ordina()


## Da qui l'astronave e il gioco stanno davanti: la stessa vampa passa dietro a loro, senza uno stacco.
func _comincia_il_volo() -> void:
	s.sfondo = Node2D.new()
	s.sfondo.name = "ZebesSfondo"
	var nero := Polygon2D.new()
	nero.color = Color.BLACK
	nero.polygon = PackedVector2Array([Vector2(-700, -300), Vector2(956, -300), Vector2(956, 524), Vector2(-700, 524)])
	s.sfondo.add_child(nero)
	var vista := Sprite2D.new()
	vista.centered = false
	vista.texture = s.zebes.occhio.get_texture()
	vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vista.position = s.zebes.esce.position
	vista.scale = s.zebes.esce.scale
	s.sfondo.add_child(vista)
	s.quadro.add_child(s.sfondo)
	s.quadro.move_child(s.sfondo, s.quadro.get_node("Backdrop").get_index() + 1)
	s.cambio = 3
	# Il bianco del gioco si schiarisce a gradini su tutto: sotto al quadro non vela piu' niente.
	if s.bianco != null:
		s.bianco_era = s.bianco.layer
		s.bianco.layer = -90
	s.nave = load("res://nave.gd").new()
	add_child(s.nave)
	s.nave.prepara(cinema, s.quadro, s.pavimento, false)
	s.nave.colore = 0.55
	s.nave.urto(Vector2(-1.0, -0.4), 0.8)
	s.passi.clear()
	s.pezzi.clear()
	for nome in ["scia", "disegna"]:
		s[nome].visible = true
