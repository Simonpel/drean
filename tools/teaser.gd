extends Node
## Teaser di DREAN (solo build di debug): inquadrature vere del gioco montate a tempo sulla musica del teaser,
## da registrare col Movie Maker di Godot (vedi CONTESTO.md, §6):
##   Godot --path . --fixed-fps 30 --write-movie build/teaser/DREAN_teaser.avi -- --debug=teaser
## «EARLY FOOTAGE» resta in basso per tutto il tempo. Nessun dialogo a schermo e nessuna spiegazione.
## Scaletta (secondi): 0 sveglia 4:16 -> 4:17 · 1,5 stanza sette · 4 strada sotto la pioggia · 5,5 ponte a occhi chiusi
## · 8 scontro · 10 quattro lampi sui Distretti · 11 il mare del nucleo · 12,5 titolo · 14 «Prossimamente» · 16,5 fine.

const FINE := 16.5
var M
var W
var sopra: Node2D
var ora := ""          # la sveglia grande dell'apertura ("" = niente)
var nero := 1.0        # nero sopra il gioco
var bande := false     # bande nere sopra e sotto, da film
var cartello := 0.0    # il titolo finale (dissolvenza)
var presto := 0.0      # «Prossimamente»
var lampo := 0.0       # lampo bianco a ogni stacco
var t := 0.0
var _st := {}

func _ready() -> void:
	M = G.main
	W = M.world
	var l := CanvasLayer.new()
	l.layer = 40
	add_child(l)
	sopra = Node2D.new()
	sopra.draw.connect(_disegna)
	l.add_child(sopra)
	gira.call_deferred()

func _process(dt: float) -> void:
	t += dt
	lampo = maxf(0.0, lampo - dt * 5.0)
	sopra.queue_redraw()

func fino(x: float) -> void:
	while t < x: await get_tree().process_frame

func premi(a: String, on: bool) -> void:
	if _st.get(a, false) == on: return
	_st[a] = on
	var k := {"ok": KEY_Z, "occhi": KEY_X, "sx": KEY_LEFT, "dx": KEY_RIGHT, "su": KEY_UP, "giu": KEY_DOWN}
	var e := InputEventKey.new()
	e.physical_keycode = k[a]
	e.keycode = k[a]
	e.pressed = on
	Input.parse_input_event(e)

func lascia() -> void:
	for a in _st.keys(): premi(a, false)

## Una mappa pronta da riprendere: niente nome del posto, niente tasto X disegnato, niente cartelli che partono da soli.
func mappa(id: String, segno: String, cap: int, flag := {}) -> void:
	lascia()
	G.new_game()
	G.maxhp = 999
	G.hp = 999
	G.f["cap"] = cap
	G.f["stato"] = 2
	for k in ["sa_occhi", "_hb", "_hf", "_hx", "_hd"]: G.f[k] = 1
	for k in flag: G.f[k] = flag[k]
	for k in W.read_maps()[id].defs:
		if W.read_maps()[id].defs[k].type == "trig": G.f["t_%s_%s" % [id, k]] = 1
	M.dlg.stop()
	M.battle.visible = false
	M.battle.state = "off"
	M.mode = "world"
	W.frozen = false
	W.load_map(id, segno)
	W.name_t = 0.0
	W.grace = 99.0
	M.lid.set_shader_parameter("aperto", 1.0)
	lampo = 1.0

func entrata(id: String) -> String:
	var dd: Dictionary = W.read_maps()[id].defs
	for k in dd: if dd[k].type in ["door", "spawn", "save"]: return k
	return dd.keys()[0]

func gira() -> void:
	G.cfg.mus = 0.0   # la musica del gioco tace: suona quella del teaser, montata sugli stacchi (rumori e ambienti restano)
	Snd.apply()
	Snd.music("silenzio", 0.01)
	M.menu.close()
	var mus := AudioStreamPlayer.new()
	add_child(mus)
	var w: AudioStreamWAV = (load("res://assets/music/teaser.wav") as AudioStreamWAV).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_DISABLED
	mus.stream = w
	mus.volume_db = linear_to_db(0.7)
	mappa("cli_stanza", "S", 0)
	lampo = 0.0
	mus.play()
	t = 0.0
	# 0 - 1,5: al buio, la sveglia della stanza sette
	ora = "4:16"
	await fino(1.0)
	ora = "4:17"
	Snd.sfx("leva", 0.5, 0.6)
	await fino(1.5)
	# 1,5 - 4: la bambina che non dorme, il padre che cuce
	ora = ""
	nero = 0.0
	bande = true
	lampo = 0.6
	premi("dx", true)
	await fino(3.1)
	premi("dx", false)
	await fino(4.0)
	# 4 - 5,5: Ivo sotto la pioggia, fra la gente
	mappa("strada", entrata("strada"), 1)
	premi("dx", true)
	await fino(5.5)
	# 5,5 - 8: chiude gli occhi e il ponte c'è
	mappa("prova", "C", 0, {"k_prova_M": 1})
	W.player.position = Vector2(8 * 16 + 8, 16 * 16 - 1)
	W.player.dirn = "right"
	await fino(6.0)
	premi("occhi", true)
	await fino(6.25)
	premi("dx", true)
	await fino(7.8)
	premi("dx", false)
	await fino(7.95)
	premi("occhi", false)
	await fino(8.0)
	# 8 - 10: lo scontro: l'arena è un occhio
	lascia()
	var B = M.battle
	B.E = load("res://data/enemies.gd").DATA["clara"]
	B.eid = "clara"
	B._setup()
	B.lv = 1.0
	M.mode = "battle"
	B.visible = true
	B._begin("spiral:rate=.16,sp=70,arms=3")
	B.bubble = "Era buono?"
	B.open_amt = 1.0
	for i in 50: B._dodge(1.0 / 60.0, true)   # i colpi sono già in volo quando si stacca sullo scontro
	B.inv = 99.0
	B.state = "dodge"
	lampo = 1.0
	premi("sx", true)
	await fino(8.6)
	premi("sx", false)
	premi("su", true)
	await fino(8.85)
	premi("occhi", true)
	await fino(8.95)
	premi("occhi", false)
	premi("su", false)
	premi("dx", true)
	await fino(9.55)
	premi("occhi", true)
	await fino(9.65)
	premi("occhi", false)
	await fino(10.0)
	B.inv = 0.0
	# 10 - 11: quattro lampi, uno per Distretto, a tempo
	var k := 0
	for z in [["dom_piazza", 1], ["mar_spiaggia", 2], ["mer_vie", 3], ["arc_corsie", 4]]:
		mappa(z[0], entrata(z[0]), z[1])
		M.glitch = 0.5
		k += 1
		await fino(10.0 + k * 0.25)
	# 11 - 12,5: il mare fermo del nucleo, con chi è stato liberato
	mappa("nuc_mare", "1", 7, {"olmo_sveglio": 1, "bruna_sveglia": 1, "zeno_amico": 1, "gregorio_amico": 1, "pim_amico": 1})
	await fino(11.3)
	premi("dx", true)
	await fino(12.5)
	lascia()
	# 12,5 - 16,5: il titolo
	bande = false
	nero = 1.0
	lampo = 0.0
	create_tween().tween_property(self, "cartello", 1.0, 0.5)
	await fino(14.0)
	create_tween().tween_property(self, "presto", 1.0, 0.6)
	await fino(FINE)
	get_tree().quit()

func _disegna() -> void:
	var s := sopra
	if nero > 0.0: s.draw_rect(Rect2(0, 0, 480, 270), Color(0.012, 0.01, 0.025, nero))
	if bande:
		s.draw_rect(Rect2(0, 0, 480, 18), Color.BLACK)
		s.draw_rect(Rect2(0, 252, 480, 18), Color.BLACK)
	if ora != "":
		var x := 240 - Txt.width(ora) * 3
		Txt.draw(s, Vector2(x + 2, 98), ora, Color(0.35, 0.03, 0.02), -1, 6)
		Txt.draw(s, Vector2(x, 96), ora, Color("ff4a3a"), -1, 6)
	if cartello > 0.0:
		var a := cartello
		Txt.center(s, Vector2(242, 88), "DREAN", Color(0.3, 0.25, 0.6, a), 5)
		Txt.center(s, Vector2(240, 86), "DREAN", Color(1, 1, 1, a), 5)
		s.draw_line(Vector2(240 - 80 * a, 158), Vector2(240 + 80 * a, 158), Color(1, 0.7, 0.36, a * 0.8))
		Txt.center(s, Vector2(240, 166), "un gioco di Simone Pellegrini", Color(0.66, 0.64, 0.74, a))
	if presto > 0.0:
		Txt.center(s, Vector2(240, 196), "PROSSIMAMENTE", Color(1, 0.7, 0.36, presto))
	if lampo > 0.0: s.draw_rect(Rect2(0, 0, 480, 270), Color(1, 1, 1, lampo * 0.3))
	Txt.draw(s, Vector2(10, 255), "EARLY FOOTAGE", Color(1, 1, 1, 0.72))
