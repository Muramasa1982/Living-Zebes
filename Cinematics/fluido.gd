extends Node
## Fotogrammi al secondo per Super Metroid: Rebirth. Il gioco si muove sempre a 60 passi al secondo, qualunque sia il valore scelto:
## sopra i 60 le immagini in piu' sono calcolate fra un passo e l'altro, quindi tempi, salti e danni non cambiano.
## Fa anche raccogliere la memoria del gioco poco per volta: vedi _regola_memoria.
## Si sceglie con F9 (dalla 2.2.0 il menu e' nuovo), o nelle versioni prima in OPZIONI > GRAFICA, sulla riga SCHERMO, con sinistra e destra. La scelta resta in fluido.cfg, accanto al gioco.

const VALORI: Array[int] = [30, 60, 90, 120, 144, 165, 200, 240]
const RITARDO := 0.35 ## Secondi prima che il tasto tenuto premuto ripeta, e poi fra uno scatto e l'altro.
const SCATTO := 0.12

var scelta := 60
var grafica: Array[String] = []
var schermo: Array[String] = []
var riga: Label = null
var valore: Label = null
var tenuto := 0.0
var sincronia := DisplayServer.VSYNC_ENABLED
var verso_prima := 0
var guarda := 0
var schermo_hz := 60.0
var cerca := 0
var _file := ""
var gioco: Node = null
var samus: Node2D = null
var effetti: Node = null
var addosso: Array[Node2D] = [] ## Cio' che ricalca Samus, e cio' che scorre con chi si muove da se'.
var scorrono: Array[Node2D] = []
var era := Vector2.ZERO
var sta := Vector2.ZERO
var quanti := 0
var cerca_samus := 0
var luci := {} ## Tutte le luci, e dov'erano al passo prima.
var mosso := false

## Quanta memoria nuova (in esadecimale: 4 MB) il gioco riempie prima di raccogliere quella vecchia. Da solo sceglie in base alla memoria
## interna del processore: con quelle grandi (Ryzen X3D) ne riempie tantissima e poi si ferma per raccoglierla tutta insieme, uno scatto
## ogni pochi secondi. Poca per volta non si nota. Non cambia niente di come si gioca.
const MEMORIA := ["DOTNET_GCgen0size", "400000"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	var cartella := OS.get_executable_path().get_base_dir()
	_file = cartella.path_join("fluido.cfg")
	if _regola_memoria():
		return
	var c := ConfigFile.new()
	if c.load(_file) == OK:
		var letto := int(c.get_value("fluido", "fotogrammi", 60))
		if letto in VALORI:
			scelta = letto
	_aiutanti()
	get_tree().node_added.connect(_nata)
	sincronia = DisplayServer.window_get_vsync_mode()
	_leggi_parole(cartella.path_join("assets/languages"))
	# Samus che mira a ogni angolo: sta in un file suo.
	if FileAccess.file_exists("res://mira.gd"):
		add_child(load("res://mira.gd").new())


## Il valore si legge solo all'avvio: la prima volta il gioco si chiude e si riapre subito da solo, come fa quando si cambia RENDERER.
## Vero se sta per riaprirsi. Mai due volte di fila: se la riapertura non portasse il valore con se', si gioca come prima.
func _regola_memoria() -> bool:
	if OS.get_environment(MEMORIA[0]) != "":
		return false
	var c := ConfigFile.new()
	c.load(_file)
	var ora := int(Time.get_unix_time_from_system())
	if not c.get_value("fluido", "memoria", true) or absi(ora - int(c.get_value("fluido", "riaperto", 0))) < 20:
		return false
	c.set_value("fluido", "riaperto", ora)
	if c.save(_file) != OK:
		return false
	OS.set_environment(MEMORIA[0], MEMORIA[1])
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()
	return true


## Le parole del menu, in tutte le lingue del gioco.
func _leggi_parole(dove: String) -> void:
	for nome in DirAccess.get_files_at(dove):
		if not nome.ends_with(".json"):
			continue
		var testo := FileAccess.get_file_as_string(dove.path_join(nome))
		for coppia in [["menu_graphics", grafica], ["menu_display", schermo]]:
			var r := RegEx.create_from_string("\"" + coppia[0] + "\"\\s*:\\s*\"([^\"]+)\"")
			var m := r.search(testo)
			if m != null:
				coppia[1].append(m.get_string(1).to_upper())
	if grafica.is_empty():
		grafica.append("GRAFICA")
	if schermo.is_empty():
		schermo.append("SCHERMO")


func _applica() -> void:
	# Oltre quelli dello schermo la sincronia verticale li fermerebbe: la si lascia andare, e torna com'era se la scelta scende.
	guarda -= 1
	if guarda <= 0:
		guarda = 240
		schermo_hz = DisplayServer.screen_get_refresh_rate()
	var vuole := DisplayServer.VSYNC_DISABLED if schermo_hz > 0.0 and scelta > int(ceil(schermo_hz)) else sincronia
	if DisplayServer.window_get_vsync_mode() != vuole:
		DisplayServer.window_set_vsync_mode(vuole)
	# Quando i fotogrammi scelti sono quelli dello schermo e' lui a dare il tempo: due freni insieme si intralciano e ne fanno perdere.
	# Il limite resta un poco sopra, per chi tiene spenta la sincronia nei pannelli della scheda video.
	var limite := scelta
	if vuole != DisplayServer.VSYNC_DISABLED and absf(schermo_hz - float(scelta)) < 2.0:
		limite = scelta + 40
	if Engine.max_fps != limite:
		Engine.max_fps = limite
	var fini := scelta > 60
	if get_tree().physics_interpolation != fini:
		get_tree().physics_interpolation = fini


## La riga SCHERMO, quando il menu la mostra.
func _trova(da: Node) -> Label:
	for figlio in da.get_children():
		if figlio is Label and String(figlio.name).begins_with("Name") and figlio.is_visible_in_tree():
			var parole: String = figlio.text.to_upper().trim_suffix(">").strip_edges()
			if parole in schermo:
				return figlio
		elif figlio.name == &"Rows" or not (figlio is Node2D or figlio is Label):
			var t := _trova(figlio)
			if t != null:
				return t
	return null


## F9 passa al valore dopo, e dall'ultimo torna al primo. Il valore si legge per poco in alto a sinistra.
func _input(tasto: InputEvent) -> void:
	if tasto is InputEventKey and tasto.pressed and not tasto.echo and tasto.keycode == KEY_F9:
		_scegli(VALORI[(VALORI.find(scelta) + 1) % VALORI.size()])
		_avvisa()


func _scegli(quale: int) -> void:
	scelta = quale
	var c := ConfigFile.new()
	c.load(_file)
	c.set_value("fluido", "fotogrammi", scelta)
	c.save(_file)


var avviso: Label = null
var avviso_moto: Tween = null

func _avvisa() -> void:
	if avviso == null:
		var piano := CanvasLayer.new()
		piano.layer = 120
		add_child(piano)
		avviso = Label.new()
		avviso.position = Vector2(12, 8)
		avviso.add_theme_font_size_override("font_size", maxi(12, int(get_viewport().get_visible_rect().size.y / 30.0)))
		avviso.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
		avviso.add_theme_color_override("font_outline_color", Color.BLACK)
		avviso.add_theme_constant_override("outline_size", 6)
		piano.add_child(avviso)
	avviso.text = str(scelta) + " FPS"
	avviso.modulate.a = 1.0
	if avviso_moto != null:
		avviso_moto.kill()
	avviso_moto = create_tween()
	avviso_moto.tween_interval(1.4)
	avviso_moto.tween_property(avviso, "modulate:a", 0.0, 0.4)


func _verso() -> int:
	var v := 0
	if Input.is_key_pressed(KEY_LEFT):
		v -= 1
	if Input.is_key_pressed(KEY_RIGHT):
		v += 1
	for p in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_LEFT) or Input.get_joy_axis(p, JOY_AXIS_LEFT_X) < -0.6:
			v -= 1
		if Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_RIGHT) or Input.get_joy_axis(p, JOY_AXIS_LEFT_X) > 0.6:
			v += 1
	return signi(v)


func _menu(delta: float) -> void:
	cerca -= 1
	if not is_instance_valid(riga) or not riga.is_visible_in_tree():
		riga = null
		if cerca <= 0:
			cerca = 6
			var gioco := get_tree().root.get_node_or_null("GameLoop")
			if gioco != null:
				riga = _trova(gioco)
				valore = null if riga == null else riga.get_parent().get_node_or_null(String(riga.name).replace("Name", "Value"))
	if riga == null or not is_instance_valid(valore):
		return
	var scritto := str(scelta) + " FPS"
	if valore.text != scritto:
		valore.text = scritto
		valore.visible = true
	var cursore := riga.get_parent().get_parent().get_node_or_null("Cursor") as Node2D
	var sopra := cursore != null and absf(cursore.global_position.y - riga.global_position.y - 6.0) < 6.0
	var v := _verso() if sopra else 0
	if v == 0:
		tenuto = 0.0
	elif v != verso_prima or tenuto > RITARDO:
		tenuto = 0.0 if v != verso_prima else RITARDO - SCATTO
		var i := clampi(VALORI.find(scelta) + v, 0, VALORI.size() - 1)
		if VALORI[i] != scelta:
			_scegli(VALORI[i])
	else:
		tenuto += delta
	verso_prima = v


## Il gioco si muove 60 volte al secondo; sopra i 60 fotogrammi le figure scivolano da un passo all'altro. Gli effetti no, e in due modi:
## li ridisegnava a ogni immagine (a 240 quattro volte, tre delle quali uguali), e quelli che ricalcano i pixel di Samus stavano gia' dove
## lei arrivera' alla fine del passo. Qui si ridisegnano una volta per passo, e cio' che le sta addosso scivola con lei.
class Dopo extends Node:
	var capo: Node

	func _physics_process(_delta: float) -> void:
		capo.riaccendi()
		capo.segna()


func _aiutanti() -> void:
	var x := Dopo.new()
	x.capo = self
	x.process_mode = Node.PROCESS_MODE_ALWAYS
	x.process_physics_priority = 100000
	add_child(x)


## Il gioco si e' mosso: in questa stessa immagine gli effetti si ridisegnano. Va detto adesso, prima che l'immagine cominci: il motore
## guarda chi deve lavorare una volta sola, all'inizio.
func riaccendi() -> void:
	if not is_instance_valid(gioco):
		gioco = get_tree().root.get_node_or_null("GameLoop")
	if gioco != null and not gioco.is_processing():
		gioco.set_process(true)


## Finita l'immagine: se la prossima non porta un passo nuovo gli effetti restano come sono. Quando le immagini arrivano lente, o a 60,
## si ridisegna sempre, come fa il gioco da solo.
func _riposa(delta: float) -> void:
	if not is_instance_valid(gioco):
		return
	var riposa := scelta > 60 and delta < 0.0105 and get_tree().physics_interpolation
	if gioco.is_processing() == riposa:
		gioco.set_process(not riposa)


## Dopo ogni passo: dov'era Samus e dov'e', e quali effetti le stanno addosso.
func segna() -> void:
	mosso = true
	if scelta <= 60 and addosso.is_empty() and scorrono.is_empty():
		return
	if not is_instance_valid(samus) or not samus.is_inside_tree():
		samus = null
		addosso.clear()
		scorrono.clear()
		cerca_samus -= 1
		if cerca_samus > 0:
			return
		cerca_samus = 10
		var quadro := get_tree().root.get_node_or_null("GameLoop/Picture")
		if quadro == null:
			return
		for modo in quadro.get_children():
			for stanza in modo.get_children():
				if stanza is Node2D and stanza.has_node("Samus") and stanza.has_node("Looks"):
					samus = stanza.get_node("Samus")
					effetti = stanza.get_node("Looks")
		if samus == null:
			return
		# La luce che si vede nell'aria e' disegnata a parte, gia' al suo posto: farla scivolare la staccava dalla sua lampada.
		var campi := quadro.get_node_or_null("LightFields")
		if campi != null:
			for campo in campi.get_children():
				if campo.has_node("Beams"):
					campo.get_node("Beams").physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		era = samus.position
		sta = era
	era = sta
	sta = samus.position
	if effetti.get_child_count() != quanti or addosso.is_empty():
		quanti = effetti.get_child_count()
		addosso.clear()
		scorrono.clear()
		for effetto in effetti.get_children():
			var n := String(effetto.name)
			for voce in [["looks_viva_mira", ["colpo", "aria"], addosso], ["looks_viva_luce", ["luce"], addosso], ["looks_viva_nemici", ["corpo", "fronte", "luce"], scorrono], ["looks_resti_", ["pezzi"], scorrono], ["looks_viva_pioggia", ["gocce"], scorrono]]:
				if n.begins_with(voce[0]):
					for penna in voce[1]:
						var p := effetto.get_node_or_null(penna) as Node2D
						if p != null:
							p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
							voce[2].append(p)


## Sopra i 60 il motore fa scivolare anche le luci. Ma quelle appena nate partivano dall'angolo della stanza, e quelle riusate da dove
## servivano prima: per quattro immagini un chiarore attraversava lo schermo. Chi nasce, si accende, salta o si gira di colpo ci sta subito.
func _nata(n: Node) -> void:
	if n is Light2D:
		luci[n] = null


func _luci() -> void:
	mosso = false
	if scelta <= 60:
		return
	for luce in luci.keys():
		if not is_instance_valid(luce):
			luci.erase(luce)
			continue
		if not luce.is_inside_tree():
			continue
		if not luce.enabled:
			luci[luce] = null
			continue
		var ora: Transform2D = luce.global_transform
		var prima = luci[luce]
		if prima == null or prima.origin.distance_squared_to(ora.origin) > 576.0 or absf(prima.x.angle_to(ora.x)) > 0.5:
			luce.reset_physics_interpolation()
		luci[luce] = ora


## A ogni immagine: quanto del passo si vede gia'.
func _scivola() -> void:
	if addosso.is_empty() and scorrono.is_empty():
		return
	if not is_instance_valid(samus):
		addosso.clear()
		scorrono.clear()
		return
	var fini := get_tree().physics_interpolation and scelta > 60
	var tra := Engine.get_physics_interpolation_fraction() if fini else 1.0
	var via := (sta - era) * (tra - 1.0)
	for p in addosso:
		if is_instance_valid(p) and p.visible:
			p.position = via
	for p in scorrono:
		if is_instance_valid(p) and p.visible and p.material is ShaderMaterial:
			p.material.set_shader_parameter("tra", tra)


func _process(delta: float) -> void:
	_applica()
	_riposa(delta)
	_scivola()
	if mosso:
		_luci()
	_menu(delta)
