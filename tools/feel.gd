extends Node
## Prova della «sensazione di gioco» (30/11), con finestra:  Godot --path . -- --debug=feel:<cartella>
## Misura ogni ritocco coi tasti veri e salva qualche schermata in <cartella> (nei percorsi | al posto di :).
## Stampa una riga per prova; «SBAGLIATO» = non va.

var arg := ""
var dir := ""
var M
var W
var err := 0
var _st := {}

func _ready() -> void:
	M = G.main
	W = M.world
	dir = arg.replace("|", ":")
	DirAccess.make_dir_recursive_absolute(dir)
	gira.call_deferred()

func esito(nome: String, ok: bool, det: String) -> void:
	if not ok: err += 1
	print("%s %s: %s" % ["ok        " if ok else "SBAGLIATO ", nome, det])

func frame() -> void:
	await get_tree().process_frame

func aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout

func premi(a: String, on: bool) -> void:
	if _st.get(a, false) == on: return
	_st[a] = on
	var k := {"ok": KEY_Z, "occhi": KEY_X, "sx": KEY_LEFT, "dx": KEY_RIGHT, "su": KEY_UP, "giu": KEY_DOWN, "corri": KEY_CTRL}
	var e := InputEventKey.new()
	e.physical_keycode = k[a]
	e.keycode = k[a]
	e.pressed = on
	Input.parse_input_event(e)

func lascia() -> void:
	for a in _st.keys(): premi(a, false)

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(n))

func mappa(id: String, segno: String, flag := {}) -> void:
	lascia()
	G.new_game()
	for k in ["sa_occhi", "_hb", "_hf", "_hx", "_hd"]: G.f[k] = 1
	for k in flag: G.f[k] = flag[k]
	for k in W.read_maps()[id].defs:
		if W.read_maps()[id].defs[k].type == "trig": G.f["t_%s_%s" % [id, k]] = 1
	M.menu.close()
	M.dlg.stop()
	M.battle.visible = false
	M.battle.state = "off"
	M.mode = "world"
	W.frozen = false
	W.load_map(id, segno)
	W.grace = 99.0
	W.name_t = 0.0
	M.lid.set_shader_parameter("aperto", 1.0)
	await frame()

func gira() -> void:
	await mappa("prova", "C")
	await tremolio()
	if arg.contains("solo"):
		get_tree().quit()
		return
	await porte()
	await corsa_e_passi()
	await palpebre_ponte()
	await guarda_avanti()
	await dialoghi()
	await scontro()
	print("FINE feel errori=", err)
	get_tree().quit()

# ---------------------------------------------------------------- 1. Ivo non trema più mentre la telecamera lo segue
## Si muove Ivo di frazioni di pixel e si guarda dove finisce davvero sullo schermo, col calcolo vecchio e col nuovo.
func tremolio() -> void:
	await mappa("strada", "1")
	W.set_process(false)
	W.ground.visible = false
	W.vita.visible = false
	W.over.visible = false
	for e in W.ents: e.visible = false
	var luce: CanvasItem = null   # il livello della luce e della TV vecchia: spento solo per misurare
	for l in M.get_children():
		if l is CanvasLayer and l.layer == 15: luce = l.get_child(0)
	luce.visible = false
	W.player.spr.self_modulate = Color(8, 0, 8)   # magenta acceso: così sullo schermo si trova solo Ivo
	var risultati := {}
	for modo in ["vecchio", "nuovo", "floor"]:
		var xs := {}
		var base := Vector2(400.3, 150.6)
		for i in 40:
			W.player.position = base + Vector2(i * 0.47, i * 0.29)
			var off := Vector2(240, 143)
			var cam: Vector2 = (W.player.position - off).floor() if modo == "vecchio" else (W.player.position.round() - off if modo == "nuovo" else W.player.position.floor() - off)
			W.position = -cam
			await RenderingServer.frame_post_draw
			await frame()
			await RenderingServer.frame_post_draw
			var r := _ivo_box(get_viewport().get_texture().get_image())
			xs["%d,%d" % [r.position.x, r.position.y]] = true
		risultati[modo] = xs.size()
		print("   ", modo, ": ", xs.keys())
	esito("Ivo fermo al centro mentre la telecamera lo segue", risultati.nuovo == 1, "posizioni diverse sullo schermo in 40 passi: prima %d, ora %d" % [risultati.vecchio, risultati.nuovo])
	W.player.spr.self_modulate = Color.WHITE
	luce.visible = true
	W.ground.visible = true
	W.vita.visible = true
	W.over.visible = true
	W.set_process(true)

func _ivo_box(img: Image) -> Rect2i:
	var r := Rect2i()
	var primo := true
	for y in range(90, 200):
		for x in range(190, 300):
			var c := img.get_pixel(x, y)
			if c.r > 0.45 and c.b > 0.45 and c.g < 0.2:
				if primo:
					r = Rect2i(x, y, 1, 1)
					primo = false
				else: r = r.expand(Vector2i(x, y))
	return r

# ---------------------------------------------------------------- 2. arrivando storti a un passaggio stretto si scivola dentro
func porte() -> void:
	var maps: Dictionary = W.read_maps()
	var provati := 0
	var passati := 0
	var muro_ok := 0
	var muro_n := 0
	for id in ["prova", "ufficio", "dom_casa", "mar_faro_in", "arc_corsie", "bia_stanze", "casa", "torre", "mer_vie"]:
		if not maps.has(id): continue
		await mappa(id, maps[id].defs.keys()[0] if not maps[id].defs.is_empty() else "")
		W.set_process(false)
		var trovati := 0
		for y in range(1, W.R - 2):
			for x in range(1, W.W - 1):
				# un passaggio largo una casella, in verticale: pavimento sopra e sotto, muro a destra e a sinistra
				if trovati >= 3: break
				if W.tile_solid(x, y) or not W.tile_solid(x - 1, y) or not W.tile_solid(x + 1, y): continue
				if W.tile_solid(x, y + 1) or W.tile_solid(x, y - 1) or W.tile_solid(x - 1, y + 1) or W.tile_solid(x + 1, y + 1): continue
				if W.mk.has(Vector2i(x, y)) or W.mk.has(Vector2i(x, y + 1)): continue
				trovati += 1
				for s in [-5.0, 5.0]:
					var start := Vector2(x * 16 + 8 + s, (y + 1) * 16 + 11)
					if not W.free_at(start, W.player): continue
					W.player.position = start
					provati += 1
					for i in 50: W.move(W.player, Vector2(0, -88.0 / 60.0))
					if W.player.position.y < y * 16 + 8: passati += 1
					else: print("   non passa: ", id, " ", Vector2i(x, y), " da ", s)
		# contro un muro dritto non deve scivolare da nessuna parte
		for y in range(1, W.R - 1):
			if muro_n >= 6: break
			for x in range(2, W.W - 2):
				if W.tile_solid(x, y) or not W.tile_solid(x, y - 1) or not W.tile_solid(x - 1, y - 1) or not W.tile_solid(x + 1, y - 1): continue
				if W.tile_solid(x - 1, y) or W.tile_solid(x + 1, y): continue
				var start := Vector2(x * 16 + 8, y * 16 + 11)
				if not W.free_at(start, W.player): continue
				W.player.position = start
				for i in 30: W.move(W.player, Vector2(0, -88.0 / 60.0))
				muro_n += 1
				if absf(W.player.position.x - start.x) < 0.01: muro_ok += 1
				break
		W.set_process(true)
	esito("scivolare nei passaggi stretti arrivando storti di 5 pixel", provati > 0 and passati == provati, "%d su %d" % [passati, provati])
	esito("contro un muro dritto non scivola di lato", muro_ok == muro_n and muro_n > 0, "%d su %d" % [muro_ok, muro_n])

# ---------------------------------------------------------------- 3. correre e i passi
func corsa_e_passi() -> void:
	await mappa("dom_viale", "S")
	W.player.position = Vector2(4 * 16 + 8, 9 * 16 + 11)
	await aspetta(0.2)
	var v := []
	for corri in [false, true]:
		premi("corri", corri)
		var x0: float = W.player.position.x
		premi("dx", true)
		await aspetta(0.25)
		x0 = W.player.position.x
		var t0 := Time.get_ticks_msec()
		await aspetta(0.5)
		v.append((W.player.position.x - x0) / ((Time.get_ticks_msec() - t0) / 1000.0))
		premi("dx", false)
		premi("corri", false)
		await aspetta(0.2)
		W.player.position = Vector2(4 * 16 + 8, 9 * 16 + 11)
	esito("camminare e correre (Ctrl)", absf(v[0] - 88) < 12 and absf(v[1] - 132) < 16, "%.0f e %.0f pixel al secondo (attesi 88 e 132)" % v)
	var passi := 0
	for p in Snd.pool:
		if p.stream and p.stream.resource_path.contains("passo_erba"): passi += 1
	esito("passi sull'erba di Domenica", passi > 0, "%d voci con passo_erba" % passi)

# ---------------------------------------------------------------- 4. palpebre fuori dagli scontri: avviso, e sul ponte un attimo in più
func palpebre_ponte() -> void:
	await mappa("prova", "C", {"k_prova_M": 1})
	W.player.position = Vector2(11 * 16 + 8, 15 * 16 + 11)
	await aspetta(0.2)
	var t0 := Time.get_ticks_msec()
	premi("occhi", true)
	await frame()
	var foto := false
	while W.eyes or Time.get_ticks_msec() - t0 < 300:
		if not foto and W.eye_t < 0.7 and W.eye_t > 0.0 and int(Time.get_ticks_msec() / 110) % 2 == 0:
			await snap("feel_palpebre_finiscono.png")
			foto = true
		await frame()
		if Time.get_ticks_msec() - t0 > 6000: break
	var chiusi := (Time.get_ticks_msec() - t0) / 1000.0
	premi("occhi", false)
	esito("sul ponte gli occhi reggono 3,4 s più un attimo", absf(chiusi - 3.7) < 0.2, "chiusi per %.2f s" % chiusi)
	await aspetta(2.5)   # le palpebre si ricaricano
	W.player.position = Vector2(20 * 16 + 8, 15 * 16 + 11)   # sul pavimento, lontano dal ponte
	await aspetta(0.2)
	t0 = Time.get_ticks_msec()
	premi("occhi", true)
	await frame()
	while W.eyes or Time.get_ticks_msec() - t0 < 300:
		await frame()
		if Time.get_ticks_msec() - t0 > 6000: break
	chiusi = (Time.get_ticks_msec() - t0) / 1000.0
	premi("occhi", false)
	esito("sul pavimento gli occhi reggono 3,4 s", absf(chiusi - 3.4) < 0.2, "chiusi per %.2f s" % chiusi)
	await aspetta(1.0)

# ---------------------------------------------------------------- 5. la telecamera guarda un po' avanti
func guarda_avanti() -> void:
	await mappa("strada", "1")
	W.player.position = Vector2(30 * 16 + 8, W.player.position.y)
	await aspetta(0.3)
	var c0: Vector2 = W.player.position.round() + W.position
	premi("sx", true)
	await aspetta(1.2)
	var c1: Vector2 = W.player.position.round() + W.position
	await snap("feel_guarda_avanti.png")
	premi("sx", false)
	await aspetta(2.5)
	var c2: Vector2 = W.player.position.round() + W.position
	esito("guarda avanti camminando, poi torna al centro", c1.x > c0.x + 15 and absf(c2.x - c0.x) <= 2, "Ivo sullo schermo: fermo x=%d, camminando x=%d, di nuovo fermo x=%d" % [c0.x, c1.x, c2.x])

# ---------------------------------------------------------------- 6. dialoghi: pausa sulla punteggiatura, riquadro che si apre
func dialoghi() -> void:
	await mappa("casa", "S")
	var D = M.dlg
	var tempi := []
	for svelto in [false, true]:
		premi("occhi", svelto)
		var t0 := Time.get_ticks_msec()
		D.say("", "Una frase. Due, tre, quattro.")
		var foto := false
		while D.shown < D.total:
			if not svelto and not foto and D.apre > 0.2 and D.apre < 0.9:
				await snap("feel_riquadro_si_apre.png")
				foto = true
			await frame()
		tempi.append((Time.get_ticks_msec() - t0) / 1000.0)
		premi("occhi", false)
		await frame()
		D.advanced.emit()
		D.showing = false
		D.active = false
		await aspetta(0.3)
	# 29 lettere a 48 al secondo = 0,60 s; più un punto (0,24) e due virgole (0,18) = 1,02 s
	esito("pausa dopo il punto e le virgole", absf(tempi[0] - 1.02) < 0.12, "%.2f s (atteso circa 1,02; tenendo X %.2f s, senza pause)" % tempi)

# ---------------------------------------------------------------- 7. scontri: X ricordata, palpebre pronte, fermo-immagine, scia, una riga a fine scontro
func scontro() -> void:
	var B = M.battle
	G.new_game()
	B.E = load("res://data/enemies.gd").DATA["clara"]
	B.eid = "clara"
	B._setup()
	B.lv = 1.0
	M.mode = "battle"
	B.visible = true
	B._begin("vuoto:dur=99")
	B.state = "dodge"
	B.open_amt = 1.0
	B.tut_sc = 1.0
	await aspetta(0.2)
	# X premuta 0,1 s prima che le palpebre siano pronte
	B.bl = 0.0
	B.bl_cd = 0.1
	premi("occhi", true)
	await frame()
	premi("occhi", false)
	var t0 := Time.get_ticks_msec()
	var chiuse := -1.0
	var lampo := false
	while Time.get_ticks_msec() - t0 < 500:
		if B.pronte_fx > 0.0: lampo = true
		if B.bl > 0.0 and chiuse < 0.0: chiuse = (Time.get_ticks_msec() - t0) / 1000.0
		await frame()
	esito("X premuta un attimo prima vale lo stesso", chiuse > 0.0 and chiuse < 0.2, "le palpebre si chiudono dopo %.2f s" % chiuse)
	esito("segnale di palpebre pronte", lampo, "lampo visto" if lampo else "nessun lampo")
	# premuta troppo presto (0,5 s prima): non vale
	await aspetta(2.2)
	B.bl = 0.0
	B.bl_cd = 0.5
	premi("occhi", true)
	await frame()
	premi("occhi", false)
	await aspetta(0.7)
	esito("X premuta troppo presto non vale", B.bl <= 0.0 and B.bl_cd <= 0.0, "palpebre aperte: %s" % (B.bl <= 0.0))
	# colpo preso: fermo-immagine, scia sulla barra
	B._begin("rain:rate=.3,sp=60,dur=99")
	await aspetta(0.5)
	var pt0: float = B.pt
	B._hit()
	var hp_dopo := G.hp
	await frame()
	await frame()
	var pt1: float = B.pt
	var scia: float = B.hp_scia
	await snap("feel_colpo_preso.png")
	await aspetta(0.15)
	var pt2: float = B.pt
	esito("fermo-immagine quando si viene colpiti", absf(pt1 - pt0) < 0.001 and pt2 > pt1, "tempo dello schema fermo per due fotogrammi, poi riparte (%.3f → %.3f → %.3f)" % [pt0, pt1, pt2])
	await aspetta(1.6)
	esito("la barra della Veglia lascia una scia", scia > hp_dopo and absf(B.hp_scia - G.hp) < 0.5, "subito dopo il colpo scia %.1f su %d, poi %.1f" % [scia, hp_dopo, B.hp_scia])
	# palpebre di nuovo pronte: schermata col lampo
	B.bl = 0.0
	B.bl_cd = 0.06
	await aspetta(0.1)
	await snap("feel_palpebre_pronte.png")
	# fine scontro: ore e crescita in una riga sola
	M.auto = true
	await B._bottino(7, "La Lucidità sale.")
	M.auto = false
	esito("a fine scontro una riga sola", B.text == "+7 ore. La Lucidità sale.", "«%s»" % B.text)
	B.state = "off"
	B.visible = false
	M.mode = "world"
