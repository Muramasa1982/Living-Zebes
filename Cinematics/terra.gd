extends Node
## La nave di Samus nel sito d'atterraggio: scende dondolando, frena di pancia e si assesta; quando parte si scuote, si strappa da terra e si inclina.
## Si muove solo il suo disegno: dov'e' per il gioco, chi ci sta sopra e quanto ci mette, non cambia di un passo.

enum { SCENDE, FRENA, ATTENDE, SALE_LEI, FINITO, FERMA, ACCENDE = 16, STACCA, CORRE, VIA }
const PERNO := Vector2(1.0, 20.0)

var nave: Node2D = null
var pezzi: Array[Node2D] = []
var t := 0.0
var fase := -1
var da := 0.0
var rollio := 0.0
var rollio_v := 0.0
var alto := 0.0
var alto_v := 0.0
var lato := 0.0
var lato_v := 0.0
var sciacqua := 0.0
var mossa := false


func _ready() -> void:
	process_priority = 902
	get_tree().node_added.connect(_nato)


func _nato(n: Node) -> void:
	if n.name == &"Gunship" and n is Node2D:
		_prendi.call_deferred(n)


func _prendi(n: Node2D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or n.get("_phase") == null or not n.has_node("Hull"):
		return
	nave = n
	fase = -1
	pezzi = []
	# Lo scafo, la pedana e i loro bagliori, che il gioco disegna a parte.
	for p in n.get_children():
		if p is Node2D and not p is Light2D:
			pezzi.append(p)
	rollio = 0.0; rollio_v = 0.0; alto = 0.0; alto_v = 0.0; lato = 0.0; lato_v = 0.0; mossa = false


func _process(delta: float) -> void:
	if nave == null:
		return
	if not is_instance_valid(nave) or not nave.is_inside_tree():
		nave = null
		return
	if get_tree().paused:
		return
	var ora := int(nave.get("_phase"))
	if ora >= SALE_LEI and ora < ACCENDE - 1 and not mossa:
		return
	var d := clampf(delta, 0.0, 0.05)
	t += d
	da += d
	if ora != fase:
		if ora == FRENA:
			# I motori la prendono al volo: affonda sulle sue molle, e il muso si alza.
			alto_v += 95.0
			rollio_v += 0.8
		elif ora == STACCA:
			alto_v += 60.0
			rollio_v -= 0.7
		elif ora == CORRE:
			alto_v -= 70.0
			rollio_v += 0.9
		fase = ora
		da = 0.0
	var vuole := 0.0
	var x := 0.0
	var y := 0.0
	var trema := 0.0
	match ora:
		SCENDE:
			# Planata: il vento della discesa la fa dondolare, sempre meno vicino a terra.
			vuole = 0.085 * sin(t * 1.9) + 0.030 * sin(t * 4.3 + 1.0)
			x = -26.0 * vuole * 2.4
			y = 1.6 * sin(t * 3.1)
			trema = 0.35
		FRENA, ATTENDE:
			trema = 0.55 * exp(-da * 3.0)
		ACCENDE:
			var su := minf(da / 2.1, 1.0)
			vuole = 0.020 * su * sin(t * 13.0)
			y = -1.5 * su
			trema = 0.25 + 0.8 * su
		STACCA:
			vuole = 0.085 * sin(da * 1.9) * minf(da, 1.0)
			x = 18.0 * sin(da * 1.9 - 0.7) * minf(da, 1.0)
			y = 1.5 * sin(t * 2.7)
			trema = 0.7
		CORRE, VIA:
			vuole = -0.075 + 0.045 * sin(da * 2.6)
			trema = 1.0
	var n := 1 + int(d / 0.01)
	var h := d / float(n)
	for i in n:
		rollio_v += ((vuole - rollio) * 52.0 - rollio_v * 5.6) * h
		rollio += rollio_v * h
		lato_v += ((x - lato) * 24.0 - lato_v * 6.0) * h
		lato += lato_v * h
		alto_v += ((y - alto) * 88.0 - alto_v * 7.5) * h
		alto += alto_v * h
	mossa = absf(rollio) > 0.0012 or absf(alto) > 0.12 or absf(lato) > 0.12 or trema > 0.02
	# Quando il portello si apre e Samus esce, e' di nuovo al suo posto, ferma.
	var resta := 1.0
	if ora == ATTENDE:
		resta = 1.0 - smoothstep(0.9, 1.8, da)
	elif ora == SALE_LEI or ora == FINITO:
		resta = 0.0
		mossa = false
	var scossa := Vector2(sin(t * 71.0) + 0.6 * sin(t * 113.0), sin(t * 83.0 + 2.0)) * trema * 0.55
	var giro := rollio * resta
	var tutto := Transform2D(giro, Vector2.ZERO) * Transform2D(Vector2(1.0 + alto * 0.0016 * resta, 0.0), Vector2(giro * 0.12, 1.0 - alto * 0.0065 * resta), Vector2.ZERO)
	tutto.origin = PERNO + (Vector2(lato, clampf(alto, -9.0, 7.0)) + scossa) * resta - tutto.basis_xform(PERNO)
	for p in pezzi:
		if is_instance_valid(p):
			RenderingServer.canvas_item_set_transform(p.get_canvas_item(), tutto * p.transform)
