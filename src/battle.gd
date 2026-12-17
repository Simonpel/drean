extends Node2D
## Scontri. L'arena è un occhio: muovi l'iride, schiva, e batti le palpebre (X) per attraversare i colpi.
## Vinci STACCANDO (violenza) oppure portando la Lucidità del nemico a 100 e SVEGLIANDOLO.

const C0 := Vector2(240, 192)
const PR := 4.0   # raggio dell'iride
# per livello 0..7: velocità dei colpi, densità, quanto costa sbagliare approccio
const SPD := [0.9, 0.95, 1.02, 1.12, 1.18, 1.24, 1.28, 1.32]
const DENS := [0.9, 0.95, 1.05, 1.15, 1.22, 1.28, 1.34, 1.38]
const MALUS := [0.15, 0.15, 0.08, -0.1, -0.15, -0.2, -0.2, -0.2]

var E := {}
var eid := ""
var ehp := 0
var emax := 0
var luc := 0.0
var turn := 0
var mood := []
var last_mood := -1
var phase := -1
var ph := {}
var done := ""

var bg: ColorRect
var spr: Sprite2D
var mat: ShaderMaterial
var state := ""           # menu, sub, msg, dodge, strike, off
var text := ""
var tl: PackedStringArray
var shown := 0.0
var msel := 0
var sub: Array = []
var sub_sel := 0
var sub_title := ""
signal picked

# schivata
var hw := 120.0
var hh := 54.0
var open_amt := 0.0
var pup: Array = []
var centers: Array = []
var vel := Vector2.ZERO
var inv := 0.0
var bl := 0.0
var bl_cd := 0.0
var bl_got := false
var mode := "free"
var B: Array = []
var LZ: Array = []
var AO: Array = []
var S := {}
var X := {}          # lancette e fasci, comuni a tutti gli strati
var P := {}
var LY: Array = []   # strati dello schema
var pid := ""
var pt := 0.0
var pdur := 7.0
var bubble := ""
var dmgtxt: Array = []
var shake := 0.0
var hurt := 0.0
var rings: Array = []
var got := 0.0
var fxp: Array = []
var lv := 0.0
var shadow_hp := 0.0
var tries := 0
var inv0: Array = []
# lezione del primo scontro (Modulo 12-B): 0 niente, 1 muoversi, 2 arriva il muro, 3 tempo fermo finché non si batte, 4 passato, 5 gli occhi si riposano, 6 da soli
var tut := 0
var tut_sc := 1.0
var tut_mosso := 0.0
var cart := ""
var bot_dir := Vector2.ZERO   # usati solo dai test
var bot_blink := false
var bot_hits := 0
var bot_parate := 0
var lux_n := 0          # quanti colpi lucidi sono comparsi (per i test)
# il colpo lucido: se lo si attraversa chiudendo gli occhi proprio mentre arriva, ricarica le palpebre e lascia una carica
const LUX_FIN := 0.2      # quanto presto dopo aver chiuso gli occhi deve toccare l'iride
const CARICA := 12.0      # Lucidità in più per carica, spesa da sola su Parla e Sveglia
var cariche := 0
var lux_cd := 0.0
var carica_fx := 0.0
var x_buf := 0.0        # X premuta un attimo prima che le palpebre siano pronte: vale lo stesso, appena possono
var pronte_fx := 0.0    # le palpebre sono di nuovo pronte: un lampo sull'occhietto e attorno all'iride
var fermo := 0.0        # fermo-immagine dopo un colpo preso (o un colpo lucido parato)
var hp_scia := 20.0     # la barra della Veglia lascia una scia quando scende
var chiamati: Array = []   # il Sonno: chi è stato chiamato da Parla resta lì accanto fino alla fine (e il gorgo tira meno)
var chiamati_tex := {}
var usa_rig := false    # il boss è disegnato a pezzi (rig.gd): respira, e gli si parla meglio quando butta fuori l'aria
const RESPIRO := 6.0    # Lucidità in più per la cosa giusta detta mentre butta fuori l'aria
const RESPIRO_SOGLIA := 0.7
var pausa_t := 0.0      # pausa sulla punteggiatura mentre si scrive il testo
# i boss grandi a pezzi (src/rig.gd), disegnati in un SubViewport che fa da texture allo sprite,
# e la regola di ogni boss (src/regole.gd, scelta con gim= in data/enemies.gd)
var vp: SubViewport
var rig: Node2D
var reg = null

func _ready() -> void:
	visible = false
	bg = ColorRect.new()
	bg.size = Vector2(480, 270)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	var m = ShaderMaterial.new()
	m.shader = load("res://src/shaders/fosfeni.gdshader")
	bg.material = m
	add_child(bg)
	spr = Sprite2D.new()
	spr.show_behind_parent = true
	mat = ShaderMaterial.new()
	mat.shader = load("res://src/shaders/sogno.gdshader")
	spr.material = mat
	add_child(spr)
	vp = SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(8, 8)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	rig = Node2D.new()
	rig.set_script(load("res://src/rig.gd"))
	vp.add_child(rig)
	reg = load("res://src/regole.gd").new(self)

func light(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tinta", Color(1, 1 - hurt * 0.4, 1 - hurt * 0.4))
	m.set_shader_parameter("chiusi", 0.0)
	var d = 0.94 if state == "dodge" and mode == "dark" else 0.0
	m.set_shader_parameter("buio", d)
	var pts = PackedVector2Array()
	var rad = PackedFloat32Array()
	for p in pup:
		pts.append(p)
		rad.append(46.0)
	pts.append(Vector2(240, 60))
	rad.append(130.0)
	m.set_shader_parameter("n_luci", pts.size())
	while pts.size() < 10:
		pts.append(Vector2(-999, -999))
		rad.append(1.0)
	m.set_shader_parameter("luci", pts)
	m.set_shader_parameter("raggi", rad)

# ------------------------------------------------------------ flusso
func start(id: String) -> String:
	eid = id
	E = load("res://data/enemies.gd").DATA[id]
	lv = float(E.get("lv", 0))
	tries = 0
	inv0 = G.inv.duplicate()
	_setup()
	visible = true
	Snd.music(E.get("music", "scontro"), 0.3)
	await G.main.eye(true, 0.3)
	if E.get("tipo", "") == "conta":   # un momento con regole sue: niente da schivare
		var rc: String = await _conta()
		await G.main.eye(false, 0.4)
		return rc
	await msg(E.intro)
	for l in E.get("pre", []): await _line(l)
	done = ""
	if id != "modulo":
		G.f["_hd"] = 1
		G.f["_hx"] = 1
	while done == "":
		_pick_mood()
		await _player_turn()
		if done != "": break
		await _check_phase()
		if done != "": break
		await _enemy_turn()
		if G.hp <= 0:
			if await _death(): continue
			return "dead"
	var r = done
	Snd.pitch(1.0, 0.1)
	await _end(r)
	await G.main.eye(false, 0.3)
	return r

func _setup() -> void:
	for x in G.f.keys(): if x.begins_with("_x"): G.f.erase(x)
	emax = int(E.hp)
	ehp = emax
	shadow_hp = ehp
	luc = 0.0
	turn = 0
	phase = -1
	ph = {}
	last_mood = -1
	dmgtxt = []
	B = []
	bubble = ""
	tut = 0
	tut_sc = 1.0
	cart = ""
	cariche = 0
	lux_cd = 2.0
	x_buf = 0.0
	fermo = 0.0
	hp_scia = G.hp
	chiamati = []
	state = "off"
	open_amt = 0.0
	spr.region_enabled = E.has("char")
	reg.setup()
	usa_rig = false
	if E.has("char"):   # una persona invece di un mostro: il primo fotogramma del suo foglio, ingrandito
		spr.texture = load("res://assets/chars/%s.png" % E.char)
		spr.region_rect = Rect2(0, 0, 16, 24)
	elif rig.setup(E.get("spr", eid), self):   # un boss grande a pezzi (assets/boss/)
		usa_rig = true
		vp.size = rig.size()
		spr.texture = vp.get_texture()
	else: spr.texture = load("res://assets/enemies/%s.png" % E.get("spr", eid))
	spr.position = Vector2(240, 74)
	spr.modulate = Color.WHITE
	spr.scale = Vector2.ONE * float(E.get("scala", 1.0))
	mat.set_shader_parameter("dim", spr.texture.get_size())
	mat.set_shader_parameter("via", 0.0)
	mat.set_shader_parameter("freddo", 0.0)
	mat.set_shader_parameter("lampo", 0.0)
	mat.set_shader_parameter("onda", float(E.get("onda", 1.0)))
	var c: Array = E.get("bg", ["0a0814", "33266b"])
	bg.material.set_shader_parameter("ca", Color(c[0]))
	bg.material.set_shader_parameter("cb", Color(c[1]))
	if E.has("phases"): ph = E.phases[0][1]; phase = 0
	else: ph = {"pats": E.get("pats", [])}

func _death() -> bool:
	Snd.music("silenzio", 0.2)
	Snd.sfx("morte")
	state = "off"
	G.f["morti"] = G.fl("morti") + 1
	await G.main.eye(false, 1.2)
	if G.main.auto:
		G.hp = G.maxhp
		return true
	await get_tree().create_timer(0.5).timeout
	var D = G.main.dlg
	G.main.lid.set_shader_parameter("aperto", 1.0)
	visible = false
	var was = D.active
	G.main.menu.black = true
	D.etichetta = ""
	await D.say("brace", ["Ehi.", "No, qui no. Su.", "Dai. In piedi.", "Ivo. Ivo!", "Ti stavi addormentando."].pick_random())
	var k: int = await D.choose("", ["Riaprire gli occhi", "Titolo"])
	D.active = was
	D.showing = false
	G.main.menu.black = false
	if k == 1: return false
	G.hp = G.maxhp
	tries += 1
	G.inv = inv0.duplicate()
	_setup()
	visible = true
	Snd.music(E.get("music", "scontro"), 0.3)
	return true

func _pick_mood() -> void:
	var ms: Array = ph.get("moods", E.moods)
	var i = randi() % ms.size()
	if ms.size() > 1:
		while i == last_mood: i = randi() % ms.size()
	last_mood = i
	mood = [_giro(ms[i][0], "u_" + ms[i][1]), ms[i][1]]

## Un testo solo, oppure una lista: in quel caso ogni volta il successivo (il conto resta anche tra uno scontro e l'altro).
func _giro(t, k: String) -> String:
	if not t is Array: return t
	var f := "e_%s_%s" % [eid, k]
	var n := G.fl(f)
	G.f[f] = n + 1
	return t[n % t.size()]

func _check_phase() -> void:
	if not E.has("phases"): return
	var prog = maxf(1.0 - float(ehp) / emax, luc / 100.0)
	while phase + 1 < E.phases.size() and prog >= float(E.phases[phase + 1][0]):
		phase += 1
		ph = E.phases[phase][1]
		last_mood = -1
		if ph.has("music"): Snd.music(ph.music, 0.4)
		if ph.has("bg"):
			bg.material.set_shader_parameter("ca", Color(ph.bg[0]))
			bg.material.set_shader_parameter("cb", Color(ph.bg[1]))
		if ph.has("heal"): G.heal(int(ph.heal))
		if ph.has("glitch"):
			G.main.glitch = 1.0
			Snd.sfx("glitch")
		for l in ph.get("say", []): await _line(l)

func _line(l: String) -> void:
	if l.begins_with("[") and l.find("]") > 0:
		var c = l.substr(1, l.find("]") - 1)
		if not G.cond(c): return
		l = l.substr(l.find("]") + 1).strip_edges()
	var D = G.main.dlg
	l = l.trim_prefix("- ")
	var k = l.find(":")
	var was = D.active   # lo script che ha aperto lo scontro è ancora in corso
	state = "off"
	D.etichetta = "e:" + eid   # la traduzione delle battute del nemico
	if k > 0 and D.CHARS.has(l.substr(0, k)): await D.say(l.substr(0, k), l.substr(k + 1).strip_edges())
	else: await D.say("", l)
	D.active = was
	D.showing = false

func _say(t: String) -> void:
	text = G.t(t, "e:" + eid)
	tl = Txt.wrap(text, 400)
	shown = 0.0

func msg(t: String) -> void:
	_say(t)
	state = "msg"
	if G.main.auto:
		await get_tree().process_frame
		return
	await picked

func _player_turn() -> void:
	turn += 1
	while true:
		_say(mood[0])
		state = "menu"
		if G.main.auto:
			await _auto_turn()
			return
		await picked
		match msel:
			0:
				await _strike()
				return
			1:
				sub = []
				sub.append(["Osserva", "_oss"])
				for k in E.acts: sub.append([E.acts[k][0], k])
				for x in ph.get("extra", []): if G.cond(x[0]): sub.append([x[1], "x:" + x[2]])
				if await _submenu("Parla"):
					await _act(sub[sub_sel][1])
					return
			2:
				if G.inv.is_empty():
					await msg("Niente.")
					continue
				sub = []
				for it in G.inv: sub.append([G.item_name(it), it])
				if await _submenu("Tasche"):
					var it: String = G.inv[sub_sel]
					G.inv.remove_at(sub_sel)
					G.heal(G.ITEMS[it].hp)
					Snd.sfx("cura")
					await msg("%s. +%d." % [G.item_name(it), G.ITEMS[it].hp])
					return
			3:
				if luc < 100 and cariche > 0 and luc + cariche * CARICA >= 100:
					while luc < 100 and cariche > 0: _spendi()
					await _pausa(0.5)
				if luc >= 100:
					done = "wake"
					return
				await msg("Non ti sente.")
				continue

func _submenu(t: String) -> bool:
	sub_title = t
	sub_sel = 0
	state = "sub"
	await picked
	return sub_sel >= 0

func _auto_turn() -> void:
	await get_tree().process_frame
	if G.fl("_botkill"):
		_damage(int(G.atk() * 1.3))
		if ehp <= 0: done = "kill"
	elif luc >= 100: done = "wake"
	else: await _act(mood[1])

func _act(k: String) -> void:
	if k == "_oss":
		await msg(E.check)
		return
	if k.begins_with("x:"):
		var x: Array = ph.extra.filter(func(q): return q[2] == k.substr(2))[0]
		if not chiamati.has(x[2]): chiamati.append(x[2])
		for l in x[4]: await _line(l)
		_gain(float(x[3]))
		if x.size() > 5: G.f[x[5]] = 1
		return
	var a: Array = E.acts[k]
	var g := _luc()
	if k == mood[1]:
		_gain(g)
		if usa_rig and rig.respiro() > RESPIRO_SOGLIA:   # gliel'hai detto mentre buttava fuori l'aria: ti ha sentito meglio
			luc = clampf(luc + RESPIRO, 0, 100)
			Snd.sfx("nota", 0.6, 0.5)
			dmgtxt.append([spr.position + Vector2(-22, -14), "+%d" % int(RESPIRO), 1.0, Color("e8e4f4")])
		if cariche > 0: _spendi()
		await msg(_giro(a[1], "s_" + k))
	else:
		_gain(g * MALUS[int(lv)])
		if cariche > 0: _spendi()
		await msg(_giro(a[2], "n_" + k))

## Una carica se ne va da sola: Lucidità in più, verso il risveglio.
func _spendi() -> void:
	cariche -= 1
	carica_fx = 0.6
	var b = luc
	luc = clampf(luc + CARICA, 0, 100)
	Snd.sfx("carica", 1.35, 0.6)
	if luc > b: dmgtxt.append([spr.position + Vector2(18, -10), "+%d" % int(luc - b), 1.0, Color("ffe9a3")])

func _gain(v: float) -> void:
	var b = luc
	luc = clampf(luc + v, 0, 100)
	if luc > b:
		Snd.sfx("cura", 1.2, 0.7)
		dmgtxt.append([spr.position + Vector2(0, -20), "+%d" % int(luc - b), 1.0, Color("b8acff")])

## Quanta Lucidità dà la cosa giusta. Se il nemico non lo dice (luc=), dipende dal capitolo: nei primi due bastano
## due turni giusti e poi Sveglia, nei capitoli di mezzo tre, negli ultimi tre più una carica (un colpo lucido), se no quattro.
const LUC_LV := [50.0, 50.0, 50.0, 34.0, 34.0, 34.0, 30.0, 30.0]
func _luc() -> float:
	return float(E.get("luc", LUC_LV[clampi(int(lv), 0, 7)]))

## Coi boss, chi ha staccato poco (Attacco basso) non resta lì cinquanta turni: il colpo pesa di più,
## fino a quasi il doppio, finché l'Attacco non arriva a quello che avrebbe chi ha sempre staccato.
const ATK_ATTESO := [15.0, 15.0, 24.0, 30.0, 39.0, 42.0, 46.0, 46.0]
func _peso_boss() -> float:
	if not E.has("phases"): return 1.0
	return clampf(ATK_ATTESO[clampi(int(lv), 0, 7)] / maxf(1.0, float(G.atk())), 1.0, 1.75)

func _damage(d: int) -> void:
	d = int(round(d * _peso_boss()))
	ehp = maxi(0, ehp - d)
	luc = maxf(0, luc - _luc() * 0.4)
	dmgtxt.append([spr.position + Vector2(-6, -24), str(d), 1.2, Color("ff6a5a")])
	Snd.sfx("nemico")
	shake = 5.0
	create_tween().tween_method(func(v): mat.set_shader_parameter("lampo", v), 1.0, 0.0, 0.35)

func _strike() -> void:
	rings = []
	got = 0.0
	for i in 3: rings.append({"t": -0.25 - i * 0.5, "q": -1.0})
	state = "strike"
	await picked
	var q = got / 3.0
	if q <= 0.02:
		Snd.sfx("annulla")
		await msg("A vuoto.")
		return
	var d = int(round(G.atk() * (0.45 + 1.15 * q) * randf_range(0.94, 1.06)))
	if q > 0.9: dmgtxt.append([spr.position + Vector2(-34, -44), "!", 1.2, Color("ffb45c")])
	_damage(d)
	state = "off"
	G.f["_hs"] = 1
	await get_tree().create_timer(0.7).timeout
	if ehp <= 0: done = "kill"

func _enemy_turn() -> void:
	if eid == "modulo" and not G.fl("_hx") and not G.main.auto:
		await _scuola()
		return
	var ps: Array = ph.get("pats", E.get("pats", []))
	var p: String = ps[(turn - 1) % ps.size()] if E.has("phases") else ps[randi() % ps.size()]
	_begin(p)
	var ls: Array = ph.get("lines", E.get("lines", []))
	bubble = ls[randi() % ls.size()] if ls.size() > 0 else ""
	if G.main.auto:
		state = "dodge"
		for i in 260:
			_dodge(1.0 / 30.0, true)
			if pt >= pdur: break
		G.hp = maxi(G.hp, 1) if not G.fl("_mortale") else G.hp
		state = "off"
		await get_tree().process_frame
		return
	Snd.sfx("apri")
	state = "dodge"
	open_amt = 0.0
	await create_tween().tween_property(self, "open_amt", 1.0, 0.3).finished
	while pt < pdur and G.hp > 0: await get_tree().process_frame
	B = []
	LZ = []
	AO = []
	if G.hp > 0: await create_tween().tween_property(self, "open_amt", 0.0, 0.22).finished
	state = "off"
	bubble = ""

## Il primo turno del Modulo: un cartello, un muro che non si può schivare, il tempo che aspetta.
func _scuola() -> void:
	_begin("vuoto:dur=9999")
	tut_mosso = 0.0
	tut_sc = 1.0
	Snd.sfx("apri")
	state = "dodge"
	open_amt = 0.0
	await create_tween().tween_property(self, "open_amt", 1.0, 0.3).finished
	tut = 1
	cart = "«Si prega di guardarsi intorno.»"
	while tut_mosso < 70.0: await get_tree().process_frame
	await _pausa(0.4)
	tut = 2
	cart = "«Le cose arrivano addosso solo a chi le vede arrivare.»"
	_muro(_lato())
	while _dist() > 15.0: await get_tree().process_frame
	tut = 3
	tut_sc = 0.0
	bl = 0.0
	bl_cd = 0.0
	Snd.sfx("avviso", 0.7, 0.6)
	await get_tree().process_frame
	while not G.hit("occhi"): await get_tree().process_frame
	tut_sc = 1.0
	tut = 4
	while not B.is_empty() and _dist() > -20.0: await get_tree().process_frame
	cart = "«Passato. L'ha visto? Ecco.»"
	await _pausa(1.7)
	tut = 5
	bl_cd = maxf(bl_cd, 1.7)
	cart = "«Gli occhi, dopo, vogliono un momento.»"
	while bl_cd > 0.0: await get_tree().process_frame
	await _pausa(0.4)
	tut = 6
	for i in 3:
		B = []
		cart = "«Adesso senza cartello.»" if i == 0 else ["«Un po' dopo. Quando sta per toccarla.»", "«Non c'è fretta. Cioè, un po' sì.»"][i - 1]
		await _pausa(0.6)
		var hp0 := G.hp
		bl_got = false
		_muro(_lato())
		while not B.is_empty() and _dist() > -20.0: await get_tree().process_frame
		if G.hp == hp0: break
		inv = 0.0
		await _pausa(0.9)
	if G.hp > 0:
		cart = "«A essere attraversati, i moduli ci pensano su.»"
		await _pausa(2.0)
	G.f["_hx"] = 1
	tut = 0
	cart = ""
	B = []
	if G.hp > 0: await create_tween().tween_property(self, "open_amt", 0.0, 0.22).finished
	state = "off"

# ------------------------------------------------------------ contare le stelle con Andrea
## Niente colpi. Le stelle si accendono una alla volta, a tempo con la sua conta; un anello si stringe su ognuna.
## Chiudendo gli occhi (X) quando l'anello arriva, la stella è contata. Sbagliare non fa male: lei aspetta.
const NUMERI := ["Una.", "Due.", "Tre.", "Quattro.", "Cinque.", "Sei.", "Sette.", "Otto.", "Nove."]
const SVISTE := ["Quella no, l'avevo già contata.", "Aspetta. Era più su.", "Piano, eh.", "Mi sono persa. Da capo da lì.", "Non importa, ce ne sono tante."]
const CONTA_WIN := 0.2
var stelle: Array = []
var conta_t := 0.0
var contate := 0
func _conta() -> String:
	_begin("vuoto:dur=9999")
	stelle = []
	contate = 0
	conta_t = 0.0
	bubble = ""
	if G.main.auto:
		contate = NUMERI.size()
		return "wake"
	Snd.sfx("apri")
	state = "conta"
	open_amt = 0.0
	await create_tween().tween_property(self, "open_amt", 1.0, 0.5).finished
	var sviste := 0
	var di_fila := 0
	var lead := 1.5
	while contate < NUMERI.size():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if G.main.dlg.showing: continue
		conta_t += dt
		pt += dt   # serve alla nuvoletta, per scrivere le parole una alla volta
		bl = maxf(0.0, bl - dt)
		# l'iride si può muovere, ma non serve a niente
		pup[0] += G.dir() * 70.0 * dt
		pup[0].x = clampf(pup[0].x, C0.x - hw * 0.8, C0.x + hw * 0.8)
		var m := maxf(0.0, lid_h(pup[0].x, C0) - PR)
		pup[0].y = clampf(pup[0].y, C0.y - m, C0.y + m)
		var cur = null
		for s in stelle: if s.st == 0: cur = s
		if cur == null and conta_t > 0.6:
			var a := randf_range(-0.8, 0.8)
			cur = {"p": C0 + Vector2(a * hw * 0.9, randf_range(-1.0, 1.0) * lid_h(C0.x + a * hw * 0.9, C0) * 0.6), "beat": conta_t + lead, "st": 0, "age": 0.0, "lead": lead}
			stelle.append(cur)
		for s in stelle: s.age += dt
		if G.hit("occhi"):
			bl = 0.3
			Snd.sfx("palpebra", 1.0, 0.6)
			if cur != null and absf(conta_t - cur.beat) <= CONTA_WIN:
				cur.st = 1
				cur.age = 0.0
				bubble = NUMERI[contate]
				pt = 0.0
				contate += 1
				di_fila = 0
				Snd.sfx("nota", 0.8 + contate * 0.07, 0.7)
				for i in 10: fxp.append([cur.p, Vector2.from_angle(TAU * i / 10.0) * 50.0, 0.6, Color("ffe9a3")])
				lead = maxf(1.0, lead - 0.06)
				continue
			elif cur != null and conta_t > cur.beat - cur.lead + 0.3:
				_svista(cur, sviste)
				sviste += 1
				di_fila += 1
		if cur != null and cur.st == 0 and conta_t > cur.beat + CONTA_WIN:
			_svista(cur, sviste)
			sviste += 1
			di_fila += 1
		if di_fila >= 3:   # se non ci si trova, lei rallenta
			lead = minf(2.2, lead + 0.25)
			di_fila = 0
		stelle = stelle.filter(func(s): return s.st == 0 or s.age < 1.2)
	await _pausa(1.4)
	bubble = ""
	await create_tween().tween_property(self, "open_amt", 0.0, 0.4).finished
	state = "off"
	return "wake"

func _svista(s: Dictionary, n: int) -> void:
	s.st = 2
	s.age = 0.0
	bubble = SVISTE[n % SVISTE.size()]
	pt = 0.0
	Snd.sfx("annulla", 0.8, 0.4)

func _draw_conta() -> void:
	var h := hh * open_amt
	if h < 1: return
	var al := almond(C0, hw, h)
	draw_colored_polygon(al, Color(0.02, 0.015, 0.05))
	draw_polyline(al + PackedVector2Array([al[0]]), Color("e8e4f4") if bl <= 0 else Color("6a5fa8"), 2.0)
	if open_amt < 1.0: return
	for s in stelle:
		var p: Vector2 = s.p
		var k := 1.0
		var c := Color("fff2b0")
		if s.st == 1:   # contata: sale verso di lei
			p = p.lerp(spr.position + Vector2(0, 20), smoothstep(0.0, 1.2, s.age))
			c = Color("ffd24a")
		elif s.st == 2:   # persa: si spegne a scatti
			if int(s.age * 14) % 2 == 0: continue
			c = Color("8a84a0")
		else:
			k = clampf((conta_t - (s.beat - s.lead)) / 0.4, 0.2, 1.0)
			var rr: float = 6.0 + 34.0 * clampf((s.beat - conta_t) / s.lead, 0.0, 1.0)
			draw_arc(p, rr, 0, TAU, 28, Color("ffe9a3", 0.75), 1.0)
		_stella(p.floor(), 5.0 * k, c)
	if bl > 0:
		draw_colored_polygon(almond(C0, hw - 1, hh - 1), Color(0.08, 0.06, 0.16, 0.82))
		draw_polyline(PackedVector2Array([C0 - Vector2(hw, 0), C0 + Vector2(0, 10), C0 + Vector2(hw, 0)]), Color("6a5fa8"), 2.0)
		draw_arc(pup[0].floor(), 5, 0, TAU, 14, Color("b8acff"), 1.0)
	else:
		var q: Vector2 = pup[0].floor()
		draw_circle(q, 6, Color(1, 1, 1, 0.95))
		draw_circle(q, 4.6, Color("ff8a3c"))
		draw_circle(q, 2.2, Color(0.02, 0.01, 0.04))
	# quante ne mancano: nove puntini sotto l'occhio
	for i in NUMERI.size():
		draw_rect(Rect2(204 + i * 8, 252, 3, 3), Color("ffd24a") if i < contate else Color(0.2, 0.18, 0.3))

func _stella(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		pts.append(p + Vector2.from_angle(a) * ((r + 1.5) if i % 2 == 0 else (r + 1.5) * 0.45))
		dentro.append(p + Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color("3a2a10"))
	draw_colored_polygon(dentro, c)

func _pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

## Il muro parte dal lato più lontano.
func _lato() -> float:
	return 1.0 if pup[0].x > C0.x else -1.0

func _muro(s: float) -> void:
	for y in range(int(C0.y - hh), int(C0.y + hh) + 1, 9): sp(Vector2(C0.x - s * 178, y), Vector2(s * 92, 0), 4, "q", {"muro": s})

## Quanto manca perché il muro tocchi l'iride (negativo: è già passato).
func _dist() -> float:
	var d := 999.0
	for b in B: if b.has("muro"): d = minf(d, (pup[0].x - b.p.x) * b.muro)
	return d

func _end(r: String) -> void:
	state = "off"
	bubble = ""
	var o = int(E.get("ore", 4))
	if r == "wake":
		Snd.sfx("sveglio")
		var tw = create_tween()
		tw.tween_method(func(v): mat.set_shader_parameter("lampo", v), 0.0, 1.0, 0.8)
		tw.parallel().tween_property(spr, "scale", Vector2(1.12, 1.12), 0.8)
		tw.tween_method(func(v): mat.set_shader_parameter("via", v), 0.0, 1.0, 0.7)
		if not G.main.auto: await tw.finished
		for l in E.get("wake", []): await _line(l) if E.has("phases") else await msg(l)
		G.ore += o
		await _bottino(o, G.add_wake())
	else:
		Snd.sfx("stacca")
		var tw = create_tween()
		tw.tween_method(func(v): mat.set_shader_parameter("freddo", v), 0.0, 1.0, 0.5)
		tw.tween_method(func(v): mat.set_shader_parameter("via", v), 0.0, 1.0, 1.0)
		if not G.main.auto: await tw.finished
		for l in E.get("kill", []): await _line(l) if E.has("phases") else await msg(l)
		G.ore += int(o * 1.5)
		await _bottino(int(o * 1.5), G.add_callo(int(E.get("xp", o * 3))))

## Ore guadagnate e crescita in un riquadro solo (prima erano due, da chiudere uno alla volta, a ogni scontro).
func _bottino(o: int, s: String) -> void:
	var riga := (G.bi("+%d ore.", "+%d hours.") % o) if o > 0 else ""
	if s != "": riga = (riga + " " + s).strip_edges()
	if riga != "": await msg(riga)

# ------------------------------------------------------------ ingresso
func _process(dt: float) -> void:
	if not visible: return
	dt = minf(dt, 0.1)   # dopo un intoppo i colpi non saltano addosso all'iride
	queue_redraw()
	reg.tick(dt)
	shake = maxf(0, shake - dt * 14)
	hurt = maxf(0, hurt - dt * 2.5)
	carica_fx = maxf(0.0, carica_fx - dt)
	pronte_fx = maxf(0.0, pronte_fx - dt)
	if G.hp >= hp_scia: hp_scia = float(G.hp)
	elif hurt < 0.6: hp_scia = move_toward(hp_scia, float(G.hp), maxf(4.0, G.maxhp * 0.5) * dt)   # scende dopo un attimo
	var t = Time.get_ticks_msec() * 0.001
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0 and G.cfg.shake else Vector2.ZERO
	if state != "off" or true: spr.position = Vector2(240 + sin(t * 0.9) * 3, 72 + sin(t * 1.7) * 2.5)
	shadow_hp = move_toward(shadow_hp, ehp, emax * dt * 0.8)
	for d in dmgtxt:
		d[0].y -= dt * 18
		d[2] -= dt
	dmgtxt = dmgtxt.filter(func(d): return d[2] > 0)
	for p in fxp:
		p[0] += p[1] * dt
		p[2] -= dt * 2.0
	fxp = fxp.filter(func(p): return p[2] > 0)
	if G.main.dlg.showing or G.main.dlg.choosing: return
	match state:
		"msg":
			_type(dt)
			if G.hit("ok"):
				if shown < text.length(): shown = 999
				else:
					state = "off"
					picked.emit()
		"menu":
			_type(dt)
			if G.hit("dx"):
				msel = (msel + 1) % 4
				Snd.sfx("muovi")
			if G.hit("sx"):
				msel = (msel + 3) % 4
				Snd.sfx("muovi")
			if G.hit("ok"):
				Snd.sfx("ok")
				picked.emit()
		"sub":
			var n = sub.size()
			if G.hit("giu") or G.hit("su") or G.hit("dx") or G.hit("sx"):
				Snd.sfx("muovi")
				if G.hit("dx"): sub_sel = mini(sub_sel + 1, n - 1) if sub_sel % 2 == 0 else sub_sel
				if G.hit("sx"): sub_sel -= sub_sel % 2
				if G.hit("giu"): sub_sel = sub_sel + 2 if sub_sel + 2 < n else sub_sel
				if G.hit("su"): sub_sel = sub_sel - 2 if sub_sel >= 2 else sub_sel
			if G.hit("occhi") or G.hit("menu"):
				Snd.sfx("annulla")
				sub_sel = -1
				picked.emit()
			elif G.hit("ok"):
				Snd.sfx("ok")
				picked.emit()
		"strike": _strike_upd(dt)
		"dodge":
			if open_amt >= 1.0:
				if fermo > 0.0:
					fermo -= dt
					return
				var q0: Vector2 = pup[0]
				_dodge(dt * tut_sc)
				if tut == 1: tut_mosso += pup[0].distance_to(q0)

func _type(dt: float) -> void:
	if shown < text.length():
		if pausa_t > 0.0:
			pausa_t -= dt
			return
		var b = int(shown)
		var svelto: bool = Input.is_action_pressed("occhi")
		shown += dt * (120.0 if G.cfg.fast or svelto else 55.0)
		if not svelto:   # chi tiene premuto X per far presto non aspetta la punteggiatura
			for i in range(b, mini(int(shown), text.length() - 1)):
				var p: float = Txt.pausa_dopo(text[i], text[i + 1])
				if p > 0.0:
					shown = i + 1
					pausa_t = p * (0.5 if G.cfg.fast else 1.0)
					break
		if int(shown) / 3 != b / 3: Snd.sfx("blip", 0.6, 0.25)

func _strike_upd(dt: float) -> void:
	var cur = null
	for r in rings:
		r.t += dt
		if r.q < 0 and cur == null: cur = r
	if cur != null:
		var rad = 46.0 * (1.0 - cur.t / 0.85)
		if cur.t > 0.12 and G.hit("ok"):
			cur.q = clampf(1.0 - absf(rad - 14.0) / 15.0, 0, 1)
			if cur.q > 0.82: cur.q = 1.0
			got += cur.q
			Snd.sfx("battito", 0.8 + cur.q * 0.5)
			if cur.q > 0: Snd.sfx("colpo", 0.8 + cur.q * 0.4, cur.q)
			shake = cur.q * 3
		elif rad < 1.0: cur.q = 0.0
	else:
		state = "off"
		picked.emit()

# ------------------------------------------------------------ schivata
func lid_h(x: float, c: Vector2) -> float:
	var u = (x - c.x) / hw
	return hh * (1.0 - u * u)

func _begin(p: String) -> void:
	LY = []
	for part in p.split(" + "):
		var pr = {}
		var q = part.strip_edges().split(":")
		if q.size() > 1:
			for kv in q[1].split(","):
				var e = kv.split("=")
				pr[e[0]] = e[1] if e.size() > 1 else "1"
		LY.append({"pid": q[0], "P": pr, "S": {"a": 0.0, "n": 0, "b": 0.0}})
	P = LY[0].P
	pid = LY[0].pid
	mode = P.get("mode", E.get("mode", "free"))
	hw = float(P.get("hw", "120"))
	X = {}
	hh = float(P.get("hh", "54"))
	pdur = float(P.get("dur", "7.5"))
	pt = 0.0
	S = LY[0].S
	B = []
	LZ = []
	AO = []
	inv = 0.0
	bl = 0.0
	bl_cd = 0.0
	bl_got = false
	vel = Vector2.ZERO
	centers = [C0]
	if mode == "twin":
		hw = 74.0
		hh = 48.0
		centers = [C0 - Vector2(82, 0), C0 + Vector2(82, 0)]
	pup = centers.duplicate()
	if pid == "hands": pup[0] += Vector2(-60, 0)
	reg.begin()

func f(k: String, d: float) -> float:
	return float(P[k]) if P.has(k) else d

func every(key: String, dt: float, rate: float) -> bool:
	S[key] = S.get(key, rate * 0.5) + dt
	if S[key] >= rate:
		S[key] -= rate
		return true
	return false

func sp(p: Vector2, v: Vector2, r := 4.0, k := "o", ex := {}) -> Dictionary:
	var b = {"p": p, "v": v, "r": r, "k": k, "t": 0.0, "life": 9.0}
	b.merge(ex, true)
	_forse_lux(b)
	B.append(b)
	return b

func tgt() -> Vector2:
	return pup[randi() % pup.size()]

func rx() -> float:
	var c: Vector2 = centers[randi() % centers.size()]
	return c.x + randf_range(-hw, hw)

func _dodge(dt: float, bot := false) -> void:
	pt += dt
	# movimento
	var old := pup.duplicate()
	var d = G.dir() if not bot else bot_dir
	if mode == "mirror": d = -d
	if mode == "saccade":
		var j = Vector2.ZERO
		if G.hit("dx"): j.x += 1
		if G.hit("sx"): j.x -= 1
		if G.hit("giu"): j.y += 1
		if G.hit("su"): j.y -= 1
		if bot: j = Vector2(signf(bot_dir.x) if absf(bot_dir.x) > 0.4 else 0.0, signf(bot_dir.y) if absf(bot_dir.y) > 0.4 else 0.0) if every("_j", dt, 0.2) else Vector2.ZERO
		if j != Vector2.ZERO:
			for i in pup.size():
				fxp.append([pup[i], Vector2.ZERO, 0.5, Color("b8acff")])
				pup[i] += j * Vector2(26, 21)
			Snd.sfx("muovi", 1.4, 0.5)
	else:
		vel = d * (58.0 if Input.is_action_pressed("menu") else 112.0)
		if mode == "heavy": vel = vel * 0.85 + Vector2(0, 46)
		for i in pup.size():
			pup[i] += Vector2(vel.x if i == 0 else -vel.x, vel.y) * dt
	for i in pup.size():
		var c: Vector2 = centers[i]
		pup[i].x = clampf(pup[i].x, c.x - hw * 0.9, c.x + hw * 0.9)
		var m = maxf(0.0, lid_h(pup[i].x, c) - PR)
		pup[i].y = clampf(pup[i].y, c.y - m, c.y + m)
	reg.move(dt, old, bot)   # la regola del boss: fili, gorgo, sonno, mani che tremano
	# palpebre
	var cd0 := bl_cd
	bl_cd = maxf(0, bl_cd - dt)
	if cd0 > 0.0 and bl_cd <= 0.0 and not bot and open_amt >= 1.0:   # di nuovo pronte: lo si vede e lo si sente
		pronte_fx = 0.35
		Snd.sfx("blip", 1.7, 0.3)
	if not bot and G.hit("occhi"): x_buf = 0.15
	x_buf = maxf(0.0, x_buf - dt)
	if bl > 0:
		bl -= dt
		if bl <= 0 and bl_got: _gain(2.0)
	elif bl_cd <= 0 and (bot_blink if bot else x_buf > 0.0):
		x_buf = 0.0
		bl = 0.42
		bl_got = false
		bl_cd = 0.42 + G.blink_cd()
		Snd.sfx("palpebra", 1.0, 0.7)
		reg.chiusi()
	inv = maxf(0, inv - dt)
	lux_cd = maxf(0.0, lux_cd - dt)
	_pattern(dt)
	_bullets(dt)
	reg.upd(dt, bot)
	# colpi
	for q in pup:
		var lb = _lux_at(q)
		if lb != null and bl > 0.42 - LUX_FIN:
			_parata(lb, bot)
			continue
		if _touch(q):
			if bl > 0: bl_got = true
			elif inv <= 0 and not bot: _hit()
			elif inv <= 0:
				bot_hits += 1
				inv = 1.0

func _lux_at(q: Vector2):
	for b in B:
		if b.get("lux", false) and b.life > 0 and not b.has("buono") and not (b.has("wait") and b.t < b.wait) and q.distance_to(b.p) < b.r + PR - 0.6: return b
	return null

## Colpo lucido preso a occhi appena chiusi: le palpebre si ricaricano e resta una carica (al massimo 3).
func _parata(b: Dictionary, bot := false) -> void:
	b.life = 0.0
	b.lux = false
	bl_cd = minf(bl_cd, bl)
	bot_parate += 1   # contate anche coi tasti veri (i test le leggono)
	if not bot: fermo = 0.05
	if cariche < 3: cariche += 1
	carica_fx = 0.6
	Snd.sfx("carica")
	for i in 12: fxp.append([b.p, Vector2.from_angle(TAU * i / 12.0) * 70.0, 0.7, Color("ffe9a3")])

## Ogni tanto un colpo normale diventa lucido. Più spesso coi boss; il nemico può dire quanto (lux=).
func _forse_lux(b: Dictionary) -> void:
	if lux_cd > 0.0 or b.has("g") or (eid == "modulo" and tut != 0) or b.k in ["w", "d", "k", "K", "t"] or b.r > 6.5 or b.has("muro"): return
	var r: float = float(E.get("lux", 0.05 if E.has("phases") else 0.03))
	if randf() >= r: return
	for q in B: if q.get("lux", false): return
	b.lux = true
	b.k = "L"
	lux_cd = 1.6
	lux_n += 1

func _hit() -> void:
	var d = maxi(1, int(E.atk) - G.def() - clampi(tries - 1, 0, 3))
	if G.cfg.easy: d = maxi(1, int(d * 0.5))
	G.hp = maxi(0, G.hp - d)
	inv = 1.0
	hurt = 1.0
	shake = 4.0
	fermo = 0.07   # un istante fermo: si capisce cosa è successo
	Snd.sfx("danno")
	for i in 10: fxp.append([pup[0], Vector2.from_angle(randf() * TAU) * randf_range(20, 80), 0.8, Color("ff6a5a")])

func _touch(q: Vector2) -> bool:
	var R = PR - 1.2
	for b in B:
		if b.has("wait") and b.t < b.wait: continue
		if b.life <= 0 or b.has("buono"): continue
		if b.k == "w":
			var w: float = Txt.width(b.s) * 0.5
			if absf(q.x - b.p.x) < w + R - 1 and absf(q.y - b.p.y) < 5.0 + R: return true
		elif q.distance_to(b.p) < b.r + R - 0.6: return true
	for l in LZ:
		if l.t > l.warn and l.t < l.warn + l.on:
			var n = Vector2(-l.d.y, l.d.x)
			if absf((q - l.p).dot(n)) < l.w * 0.5 + R: return true
	for a in AO:
		if a.t > a.warn and a.t < a.warn + a.on:
			if a.has("rect"):
				if a.rect.grow(R - 1).has_point(q): return true
			elif q.distance_to(a.p) < a.r + R - 1: return true
	if X.has("hands") and pt > 1.0:
		for h in X.hands:
			var e: Vector2 = centers[0] + Vector2.from_angle(h[0]) * h[2]
			if Geometry2D.get_closest_point_to_segment(q, centers[0], e).distance_to(q) < 2.5 + R: return true
	if X.has("beams"):
		for bm in X.beams:
			var o: Vector2 = bm[1]
			if absf(angle_difference((q - o).angle(), bm[0])) < bm[2] and pt > 0.8: return true
	return false

func _bullets(dt: float) -> void:
	var add: Array = []
	for b in B:
		b.t += dt
		if b.has("acc"): b.v += b.acc * dt
		if b.has("home") and b.t < b.home:
			var sd: float = b.v.length()
			b.v = b.v.lerp((tgt() - b.p).normalized() * sd, minf(1.0, dt * 2.2)).normalized() * sd
		if b.has("wait"):
			if b.t < b.wait: continue
			elif b.has("aim"):
				b.v = (tgt() - b.p).normalized() * b.aim
				b.erase("aim")
		if b.has("orb"):
			b.orb[0] += b.orb[1] * dt
			b.orb[2] = maxf(0.0, b.orb[2] + b.orb[3] * dt)
			b.p = b.oc + Vector2.from_angle(b.orb[0]) * b.orb[2]
			if b.orb[2] <= 2.0: b.life = 0
		else: b.p += b.v * dt
		if b.has("sin"): b.p += b.v.orthogonal().normalized() * cos(b.t * b.sin[1]) * b.sin[0] * dt
		if b.has("bounce"):
			var c: Vector2 = centers[0] if centers.size() == 1 or absf(b.p.x - centers[0].x) < hw else centers[1]
			var m = lid_h(b.p.x, c) - b.r
			if absf(b.p.y - c.y) > m and signf(b.v.y) == signf(b.p.y - c.y) and b.t > 0.4: b.v.y *= -1
			if absf(b.p.x - c.x) > hw * 0.85 and signf(b.v.x) == signf(b.p.x - c.x) and b.t > 0.4: b.v.x *= -1
		if b.has("split") and b.t > b.split:
			b.life = 0
			var n: int = b.get("sn", 6)
			for i in n: add.append([b.p, Vector2.from_angle(TAU * i / n + b.t) * b.get("ss", 70.0)])
			Snd.sfx("botto", 1.5, 0.3)
	for a in add: sp(a[0], a[1], 3.0)
	B = B.filter(func(b): return b.t < b.life and b.p.x > -60 and b.p.x < 540 and b.p.y > 96 and b.p.y < 300)
	for l in LZ:
		var was: bool = l.t <= l.warn
		l.t += dt
		if was and l.t > l.warn: Snd.sfx("laser", 1.0, 0.5)
	LZ = LZ.filter(func(l): return l.t < l.warn + l.on)
	for a in AO:
		var was: bool = a.t <= a.warn
		a.t += dt
		if was and a.t > a.warn: Snd.sfx("botto", 1.0, 0.4)
	AO = AO.filter(func(a): return a.t < a.warn + a.on)

func laser(p: Vector2, d: Vector2, warn := 0.8, w := 12.0, on := 0.35) -> void:
	LZ.append({"p": p, "d": d.normalized(), "t": 0.0, "warn": warn, "on": on, "w": w})

func _pattern(dt: float) -> void:
	for l in LY:
		P = l.P
		pid = l.pid
		S = l.S
		_layer(dt)
	P = LY[0].P
	pid = LY[0].pid
	S = LY[0].S

func _layer(dt: float) -> void:
	var sd = f("sp", 80.0) * SPD[int(lv)]
	var rate = f("rate", 0.3) / DENS[int(lv)]
	var c: Vector2 = centers[0]
	var k: String = P.get("k", "o")
	if pt > pdur - 0.7 and pid != "lids" and pid != "beams": return
	match pid:
		"rain":
			if every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 24), Vector2(randf_range(-12, 12), sd), f("r", 4), k)
		"tears":
			if every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 20), Vector2(randf_range(-20, 20), sd * 0.3), 4, "t", {"acc": Vector2(0, sd * 1.4), "bounce": 1, "life": 3.2})
		"sides":
			if every("a", dt, rate):
				var s = 1 if S.n % 2 == 0 else -1
				S.n += 1
				sp(Vector2(c.x - s * 250, c.y + randf_range(-hh, hh) * 0.8), Vector2(s * sd, 0), f("r", 4), k)
		"sine":
			if every("a", dt, rate):
				var s = 1 if randf() < 0.5 else -1
				sp(Vector2(c.x - s * 230, c.y + randf_range(-30, 30)), Vector2(s * sd, 0), 4, k, {"sin": [90.0, 5.0]})
		"aimed":
			if every("a", dt, rate):
				var o = C0 + Vector2.from_angle(randf() * TAU) * Vector2(190, 78)
				o.y = maxf(o.y, 118)
				sp(o, Vector2.ZERO, 4, k, {"wait": 0.5, "aim": sd, "life": 6.0})
		"homing":
			if every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 20), Vector2(0, sd), 5, k, {"home": 2.6, "life": 5.0})
		"spiral":
			if every("a", dt, rate):
				S.b += 0.46
				for i in int(f("arms", 2)): sp(c, Vector2.from_angle(S.b + TAU * i / f("arms", 2)) * sd, 3.5, k, {"wait": 0.35})
		"ring":
			if every("a", dt, rate):
				var g = randf() * TAU
				var o = tgt()
				for i in 18:
					var a = TAU * i / 18.0
					if absf(angle_difference(a, g)) < f("gap", 0.55): continue
					sp(o, Vector2.ZERO, 3.5, k, {"oc": o, "orb": [a, f("rot", 0.5), 110.0, -sd]})
		"walls":
			if every("a", dt, rate):
				S.n += 1
				var s = 1 if S.n % 2 == 0 else -1
				var gy = c.y + randf_range(-hh, hh) * 0.5
				for y in range(int(c.y - hh), int(c.y + hh) + 1, 9):
					if absf(y - gy) > f("gap", 17): sp(Vector2(c.x - s * 180, y), Vector2(s * sd, 0), 4, "q")
		"floor":
			if every("a", dt, rate):
				var gx = c.x + randf_range(-hw, hw) * 0.6
				for x in range(int(c.x - hw), int(c.x + hw) + 1, 10):
					if absf(x - gx) > f("gap", 20): sp(Vector2(x, c.y - hh - 22), Vector2(0, sd * 0.8), 4, "q")
		"bounce":
			if S.n < int(f("n", 4)) and every("a", dt, 0.6):
				S.n += 1
				sp(c + Vector2(randf_range(-60, 60), -hh * 0.4), Vector2.from_angle(randf() * TAU) * sd, f("r", 6), k, {"bounce": 1, "wait": 0.5})
		"burst":
			if every("a", dt, rate): AO.append({"p": tgt() + Vector2(randf_range(-26, 26), randf_range(-16, 16)), "r": f("r", 19), "t": 0.0, "warn": f("warn", 0.8), "on": 0.28})
		"split":
			if every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 20), Vector2(0, sd), 6, k, {"split": randf_range(0.5, 1.0), "sn": int(f("sn", 6)), "ss": sd * 0.9})
		"laser":
			if every("a", dt, rate):
				var q = tgt()
				var t: String = P.get("dir", "x")
				if t == "x": t = ["h", "v", "d"].pick_random()
				laser(q, {"h": Vector2(1, 0), "v": Vector2(0, 1), "d": Vector2(1, randf_range(-1, 1))}[t], f("warn", 0.75), f("w", 12))
		"cross":
			if every("a", dt, rate):
				var q = tgt()
				laser(q, Vector2(1, 0), 0.8, 9)
				laser(q, Vector2(0, 1), 0.8, 9)
		"orbit":
			if every("a", dt, rate):
				var o = tgt()
				var a = randf() * TAU
				for i in int(f("n", 4)): sp(o, Vector2.ZERO, 4, k, {"oc": o, "orb": [a + TAU * i / f("n", 4), 2.4 * (1 if randf() < 0.5 else -1), 92.0, -sd * 0.55]})
		"lids":
			hh = lerpf(f("min", 20), 54, 0.5 + 0.5 * cos(pt * f("w", 1.8)))
			if pt < pdur - 0.7 and every("a", dt, rate):
				var s = 1 if randf() < 0.5 else -1
				sp(Vector2(c.x - s * 200, c.y + randf_range(-18, 18)), Vector2(s * sd, 0), 3.5, k)
		"hands":
			if not X.has("hands"): X.hands = [[-PI / 2, f("s1", 1.1), 130.0], [PI / 2, f("s2", -0.7), 84.0]] if f("n", 2) > 1 else [[-PI / 2, f("s1", 1.1), 130.0]]
			for h in X.hands: h[0] += h[1] * dt * minf(1.0, pt)
			if every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 20), Vector2(0, sd), 3.5, k)
		"words":
			if every("a", dt, rate):
				var ws: PackedStringArray = P.get("ws", "DORMI|RESTA|CALMA").split("|")
				var s = 1 if randf() < 0.5 else -1
				sp(Vector2(c.x - s * 230, c.y + randf_range(-hh, hh) * 0.72), Vector2(s * sd, 0), 5, "w", {"s": G.t(ws[randi() % ws.size()].replace("+", " "), "e:" + eid), "life": 12.0})
		"check":
			if every("a", dt, rate):
				var off = randi() % 2
				for ix in 8:
					for iy in 4:
						if (ix + iy + off) % 2 == 0 and randf() < f("fill", 0.85):
							var rc = Rect2(c.x - 120 + ix * 30 + 1, c.y - 56 + iy * 28 + 1, 28, 26)
							AO.append({"rect": rc, "p": rc.get_center(), "r": 15.0, "t": 0.0, "warn": f("warn", 0.9), "on": 0.3})
		"teeth":
			if every("a", dt, rate):
				var gx = c.x + randf_range(-hw, hw) * 0.6
				for x in range(int(c.x - hw * 0.9), int(c.x + hw * 0.9) + 1, 13):
					if absf(x - gx) < f("gap", 21): continue
					var m = lid_h(x, c) + 8
					var tm = m / sd + 0.1
					sp(Vector2(x, c.y - m), Vector2(0, sd), 5, "k", {"life": tm + 0.6, "wait": 0.6})
					sp(Vector2(x, c.y + m), Vector2(0, -sd), 5, "K", {"life": tm + 0.6, "wait": 0.6})
		"dice":
			if every("a", dt, rate):
				var n = 1 + randi() % 6
				sp(Vector2(rx(), c.y - hh - 20), Vector2(randf_range(-30, 30), sd * 0.8), 8, "d", {"split": randf_range(0.8, 1.2), "sn": n, "ss": sd, "num": n})
		"beams":
			if not X.has("beams"):
				X.beams = []
				for i in int(f("n", 1)): X.beams.append([PI / 2, Vector2(c.x + (i - (f("n", 1) - 1) / 2.0) * 120, 104), f("w", 0.16), i * 2.0])
			for b in X.beams: b[0] = PI / 2 + sin(pt * f("s", 1.5) + b[3]) * 0.75
			if pt < pdur - 0.7 and every("a", dt, rate): sp(Vector2(rx(), c.y - hh - 20), Vector2(0, sd), 3.5, k)
		"fan":
			if every("a", dt, rate):
				var o = Vector2(c.x + randf_range(-90, 90), 120)
				var a0 = (tgt() - o).angle()
				for i in int(f("n", 5)): sp(o, Vector2.from_angle(a0 + (i - (f("n", 5) - 1) / 2) * f("ang", 0.28)) * sd, 3.5, k, {"wait": 0.3})
		"cage":
			if every("a", dt, rate):
				var q = tgt()
				for i in 10: sp(q, Vector2.ZERO, 3.5, k, {"oc": q, "orb": [TAU * i / 10.0 + S.b, 1.7, 58.0, -f("shrink", 7.0)], "life": 3.0})
				S.b += 0.3
			if every("c", dt, rate * 0.45): sp(Vector2(rx(), c.y - hh - 20), Vector2(0, sd), 3.5, k)
		"rise":
			if every("a", dt, rate): sp(Vector2(rx(), c.y + hh + 24), Vector2(randf_range(-16, 16), -sd), f("r", 4), k)
		"mix":
			# combina due schemi in alternanza
			var two: PackedStringArray = P.get("of", "rain|aimed").split("|")
			var save = pid
			pid = two[int(pt / f("sw", 2.2)) % two.size()]
			if pid != "mix": _layer(dt)
			pid = save

# ------------------------------------------------------------ disegno
func almond(c: Vector2, w: float, h: float, n := 28) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n + 1:
		var u = -1.0 + 2.0 * i / n
		pts.append(c + Vector2(u * w, -h * (1.0 - u * u)))
	for i in range(1, n):
		var u = 1.0 - 2.0 * i / n
		pts.append(c + Vector2(u * w, h * (1.0 - u * u)))
	return pts

func _draw() -> void:
	if E.is_empty(): return
	var main = Color(E.get("col", "ffffff"))
	draw_rect(Rect2(0, 138, 480, 132), Color(0.02, 0.015, 0.04, 0.82))
	_draw_chiamati()
	if usa_rig and (state == "menu" or state == "sub" or state == "msg"): _draw_fiato()
	# barre del nemico
	var bx = 180.0
	var conta: bool = E.get("tipo", "") == "conta"
	if not conta:
		draw_rect(Rect2(bx, 4, 120, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bx, 4, 120.0 * shadow_hp / maxf(1, emax), 4), Color("c8404f"))
		draw_rect(Rect2(bx, 9, 120, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bx, 9, 1.2 * luc, 4), Color("b8acff"))
		if luc >= 100 and int(Time.get_ticks_msec() / 200) % 2 == 0: draw_rect(Rect2(bx, 9, 120, 4), Color.WHITE)
		var nome_e := G.t(E.n, "e:" + eid)
		Txt.draw(self, Vector2(bx - 4 - Txt.width(nome_e), 2), nome_e, Color("e8e4f4"))
		draw_colored_polygon(almond(Vector2(bx + 132, 11), 7, 1.0 + 3.0 * luc / 100.0, 8), Color("b8acff"))
	for p in fxp: draw_rect(Rect2(p[0].floor(), Vector2(2, 2)), Color(p[3], p[2]))
	match state:
		"dodge": _draw_arena(main)
		"conta": _draw_conta()
		"strike": _draw_strike()
		"msg", "menu", "sub": _draw_panel()
	for d in dmgtxt: Txt.shadow(self, d[0].floor() - Vector2(0, 8), d[1], Color(d[3], minf(1, d[2] * 2)), 2)
	if bubble != "" and (state == "dodge" or state == "conta"):
		var ls: PackedStringArray = Txt.wrap(G.t(bubble, "e:" + eid), 104)
		var w = 0
		for l in ls: w = maxi(w, Txt.width(l))
		var o = Vector2(240 + spr.texture.get_width() / 2.0 + 8, 34)
		draw_rect(Rect2(o, Vector2(w + 12, ls.size() * 13 + 6)), Color("f5f2ea"))
		draw_colored_polygon(PackedVector2Array([o + Vector2(0, 12), o + Vector2(-8, 18), o + Vector2(0, 20)]), Color("f5f2ea"))
		for i in ls.size(): Txt.draw(self, o + Vector2(6, 3 + i * 13), ls[i], Color("1a1622"), int(reg.bub_t * 40) - i * 18 if reg.bub_t < 3 else -1)
	if cart != "": _draw_cart()
	if not conta: _draw_hud()

## Il Sonno: quelli che Ivo ha chiamato stanno in fila a sinistra, sotto l'occhio. Nessuno spiega perché.
func _draw_chiamati() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in chiamati.size():
		var n: String = chiamati[i]
		if not chiamati_tex.has(n): chiamati_tex[n] = load("res://assets/chars/%s.png" % n)
		var tx: Texture2D = chiamati_tex[n]
		var sz := tx.get_size()
		var rr := Rect2(0, 0, 16, 24) if sz == Vector2(48, 72) else Rect2(Vector2.ZERO, sz)
		var p := Vector2(22 + i * 19, 136 - rr.size.y + roundf(sin(t * 1.3 + i * 1.7) * 0.6))
		draw_rect(Rect2(p.x + 2, 135, rr.size.x - 4, 2), Color(0, 0, 0, 0.45))
		draw_texture_rect_region(tx, Rect2(p.floor(), rr.size), rr)

## Il fiato del boss: quando butta fuori l'aria, qualche puntino chiaro gli esce dalla bocca e sale.
func _draw_fiato() -> void:
	var k := clampf((rig.respiro() - 0.5) / 0.3, 0.0, 1.0)
	if k <= 0.0: return
	var sz := Vector2(rig.size()) * spr.scale
	var m: Vector2 = spr.position - sz / 2.0 + rig.bocca() * spr.scale
	for i in 4:
		var f := fposmod(rig.t * 0.6 + i * 0.25, 1.0)
		var p := (m + Vector2(-4.0 - f * 26.0, -f * 7.0 + sin(i * 2.1 + rig.t * 2.0) * 1.2)).floor()
		var a := (1.0 - f) * k
		var s := 2.0 if f < 0.55 else 1.0
		draw_rect(Rect2(p - Vector2.ONE, Vector2(s + 2, s + 2)), Color(0.07, 0.06, 0.11, a * 0.55))
		draw_rect(Rect2(p, Vector2(s, s)), Color(0.95, 0.93, 1.0, a))

## Quanto tira meno il gorgo con qualcuno accanto (regole.gd).
func aiuto() -> float:
	return maxf(0.5, 1.0 - 0.1 * chiamati.size())

## Un cartello di legno piantato accanto al nemico.
func _draw_cart() -> void:
	var ls: PackedStringArray = Txt.wrap(G.t(cart), 130)
	var r := Rect2(14, 34, 148, ls.size() * 14 + 14)
	draw_rect(Rect2(84, r.end.y, 8, 138 - r.end.y), Color("4a3020"))
	draw_rect(Rect2(85, r.end.y, 3, 138 - r.end.y), Color("7a5434"))
	draw_rect(r.grow(2), Color("2a1a12"))
	draw_rect(r, Color("b8875a"))
	for i in 3: draw_rect(Rect2(r.position.x, r.position.y + 6 + i * (r.size.y / 3.0), r.size.x, 1), Color("a07248"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("d8a878"))
	for c in [Vector2(5, 5), Vector2(r.size.x - 7, 5)]: draw_rect(Rect2(r.position + c, Vector2(2, 2)), Color("4a3020"))
	for i in ls.size(): Txt.draw(self, r.position + Vector2(9, 7 + i * 14), ls[i], Color("2a1a12"))

func _draw_hud() -> void:
	var y = 252.0
	Txt.draw(self, Vector2(20, y), "IVO", Color("e8e4f4"))
	Txt.draw(self, Vector2(52, y), G.bi("VEGLIA", "WAKING"), Color("ffb45c"))
	draw_rect(Rect2(94, y + 3, 110, 8), Color(0.2, 0.1, 0.12))
	draw_rect(Rect2(94, y + 3, 110.0 * minf(1.0, hp_scia / G.maxhp), 8), Color("fff0d8"))   # la scia: quanto si è appena perso
	draw_rect(Rect2(94, y + 3, 110.0 * G.hp / G.maxhp, 8), Color("ffb45c") if G.hp > G.maxhp * 0.3 else Color("ff5a4a"))
	Txt.draw(self, Vector2(210, y), "%d / %d" % [G.hp, G.maxhp], Color.WHITE.lerp(Color("ff6a5a"), hurt))
	Txt.draw(self, Vector2(290, y), G.bi("PALPEBRE", "EYELIDS"), Color("8a7fc0"))
	var k = 1.0 - clampf(bl_cd / maxf(0.01, 0.42 + G.blink_cd()), 0, 1)
	var c = Vector2(364, y + 7)
	draw_colored_polygon(almond(c, 12, 5, 10), Color(0.15, 0.12, 0.25))
	if k > 0.05: draw_colored_polygon(almond(c, 12, 5 * k, 10), Color("b8acff") if k >= 1.0 else Color("5a4f90"))
	if pronte_fx > 0.0: draw_colored_polygon(almond(c, 12 + (0.35 - pronte_fx) * 14.0, 5 + (0.35 - pronte_fx) * 6.0, 10), Color(1, 1, 1, pronte_fx * 1.4))
	draw_circle(c, 2, Color(0.05, 0.03, 0.1))
	# le cariche: tre piccoli occhi accanto alle palpebre
	for i in 3:
		var q := Vector2(386 + i * 10, y + 7)
		var on := i < cariche
		var big := 1 if on and carica_fx > 0.0 and i == cariche - 1 and int(carica_fx * 20) % 2 == 0 else 0
		draw_colored_polygon(almond(q, 4.5 + big, 3 + big, 10), Color("5a4210") if on else Color(0.15, 0.12, 0.25))
		if on:
			draw_colored_polygon(almond(q, 3.5 + big, 2 + big, 10), Color("ffd24a"))
			draw_rect(Rect2(q + Vector2(-1, -1), Vector2(1, 1)), Color("fff6c8"))
	Txt.draw(self, Vector2(416, y), G.bi("%d ore", "%d hrs") % G.ore, Color("8a86a8"))

func _draw_panel() -> void:
	var D = load("res://src/dialogue.gd")
	D.panel(self, Rect2(30, 146, 420, 74), Color("6a5fa8"))
	if state == "sub":
		Txt.draw(self, Vector2(40, 142), G.t(sub_title), Color("ffb45c"))
		var off = maxi(0, int(sub_sel / 2) - 3) * 2
		for i in range(off, mini(sub.size(), off + 8)):
			var p = Vector2(46 + (i % 2) * 204, 154 + int((i - off) / 2) * 16)
			if i == sub_sel: Txt.draw(self, p - Vector2(10, 0), "►", Color("ffb45c"))
			Txt.draw(self, p, G.t(sub[i][0], "e:" + eid), Color.WHITE if i == sub_sel else Color("a8a4bc"))
	else:
		var left = int(shown)
		var m = [false, false, false]
		for i in tl.size():
			var len: int = Txt.clean(tl[i]).length()
			Txt.draw(self, Vector2(40, 153 + i * 15), tl[i], Color.WHITE, mini(left, len), 1, m)
			left -= len
			if left <= 0: break
		if state == "msg" and left >= 0: Txt.draw(self, Vector2(436, 206), "▼", Color("b8acff"))
	var names = ["STRIKE", "TALK", "POCKETS", "WAKE"] if G.en() else ["COLPISCI", "PARLA", "TASCHE", "SVEGLIA"]
	var cols = [Color("ff6a5a"), Color("8fd0f0"), Color("ffd98a"), Color("b8acff")]
	for i in 4:
		var r = Rect2(30 + i * 107, 226, 99, 19)
		var on: bool = state == "menu" and msel == i
		var cc: Color = cols[i]
		draw_rect(r, Color(cc, 0.22 if on else 0.05))
		draw_rect(r, Color(cc, 1.0 if on else 0.35), false, 1.0)
		Txt.center(self, r.get_center() - Vector2(0, 7), names[i], cc if on or (i == 3 and luc >= 100) else Color(cc, 0.6))

func _draw_strike() -> void:
	var c = Vector2(240, 188)
	draw_circle(c, 48, Color(0, 0, 0, 0.5))
	draw_arc(c, 14, 0, TAU, 32, Color("ffb45c"), 3.0)
	draw_circle(c, 5, Color("ff6a5a"))
	for r in rings:
		if r.q < 0 and r.t > 0:
			var rad = maxf(0.5, 46.0 * (1.0 - r.t / 0.85))
			draw_arc(c, rad, 0, TAU, 40, Color.WHITE if absf(rad - 14) > 4 else Color("ffd98a"), 2.0)
	var i = 0
	for r in rings:
		draw_circle(c + Vector2(74, -16 + i * 16), 4, Color(0.3, 0.3, 0.4) if r.q < 0 else Color("c8404f").lerp(Color("ffd98a"), r.q))
		i += 1
	if not G.fl("_hs"): Txt.center(self, Vector2(240, 237), G.tasto("ok"), Color("a8a4bc"))

func _draw_arena(main: Color) -> void:
	var closed = bl > 0
	for c in centers:
		var h = hh * open_amt
		if h < 1: continue
		var al = almond(c, hw, h)
		draw_colored_polygon(al, Color(0.015, 0.01, 0.03))
		draw_polyline(al + PackedVector2Array([al[0]]), Color("e8e4f4") if not closed else Color("6a5fa8"), 2.0)
		for i in 7: # ciglia
			var u = -0.75 + i * 0.25
			var a: Vector2 = c + Vector2(u * hw, -h * (1 - u * u))
			draw_line(a, a + Vector2(u * 9, -7), Color(0.91, 0.89, 0.96, 0.5), 1.0)
	if open_amt < 1.0: return
	for a in AO:
		var hot: bool = a.t > a.warn
		var al: float = 0.9 if hot else 0.16 + 0.2 * absf(sin(a.t * 14))
		var cc = Color.WHITE if hot else Color("ff6a5a")
		if a.has("rect"):
			draw_rect(a.rect, Color(cc, al), hot)
			if not hot: draw_rect(a.rect, Color(cc, al * 0.5))
		else:
			draw_circle(a.p, a.r, Color(cc, al * (1.0 if hot else 0.6)))
			if not hot: draw_arc(a.p, a.r * a.t / a.warn, 0, TAU, 24, Color(cc, 0.8), 1.0)
	for l in LZ:
		var e: Vector2 = l.d * 400
		if l.t > l.warn: draw_line(l.p - e, l.p + e, Color.WHITE, l.w * (1.0 - (l.t - l.warn) / l.on * 0.6))
		else: draw_line(l.p - e, l.p + e, Color("ff6a5a", 0.3 + 0.3 * absf(sin(l.t * 16))), 1.0)
	if X.has("hands"):
		for hd in X.hands:
			var e: Vector2 = centers[0] + Vector2.from_angle(hd[0]) * hd[2]
			draw_line(centers[0], e, main if pt > 1.0 else Color(main, 0.3), 4.0)
		draw_circle(centers[0], 5, main)
	if X.has("beams"):
		for bm in X.beams:
			var o: Vector2 = bm[1]
			var l = 170.0
			draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(bm[0] - bm[2]) * l, o + Vector2.from_angle(bm[0] + bm[2]) * l]), Color(1, 0.95, 0.7, 0.34 if pt > 0.8 else 0.12))
	reg.draw(self)   # fili, gorgo, ombra, fascio della lanterna, appello
	for b in B: if b.p.y < 248 and b.p.y > 110: _draw_b(b, main)
	# palpebra chiusa
	if tut == 3: load("res://src/world.gd").tasto(self, pup[0] + Vector2(0, -26), G.tasto("occhi"))
	if tut == 5:
		draw_rect(Rect2(284, 250, 100, 17), Color("ffb45c", 0.35 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.006))), false, 1.0)
		Txt.center(self, Vector2(364, 238 + roundf(sin(Time.get_ticks_msec() * 0.008) * 2)), "▼", Color("ffb45c"))
	if not G.fl("_hd") and turn <= 1:
		Txt.center(self, Vector2(60, 186), "◄ ▲ ▼ ►", Color("8a86a8"))
		Txt.center(self, Vector2(420, 186), G.tasto("occhi"), Color("8a86a8"))
	if closed:
		for c in centers: draw_colored_polygon(almond(c, hw - 1, hh - 1), Color(0.08, 0.06, 0.16, 0.82))
		for c in centers: draw_polyline(PackedVector2Array([c - Vector2(hw, 0), c + Vector2(0, 10), c + Vector2(hw, 0)]), Color("6a5fa8"), 2.0)
	for p in pup:
		var q: Vector2 = p.floor()
		var vis: bool = inv <= 0 or int(inv * 14) % 2 == 0
		if pronte_fx > 0.0 and not closed: draw_arc(q, 7.0 + (0.35 - pronte_fx) * 26.0, 0, TAU, 18, Color("b8acff", pronte_fx * 2.0), 1.0)
		if closed: draw_arc(q, 5, 0, TAU, 14, Color("b8acff"), 1.0)
		elif vis:
			var ic = Color("ff8a3c") if mode != "mirror" else Color("5fe0d0")
			if mode == "free": ic = reg.iride(ic)   # coi boss l'iride prende il loro colore
			if mode == "heavy": ic = Color("8fa0c8")
			if mode == "saccade": ic = Color("b8acff")
			draw_circle(q, 6, Color(1, 1, 1, 0.95))
			draw_circle(q, 4.6, ic)
			draw_circle(q, 2.2, Color(0.02, 0.01, 0.04))
			draw_rect(Rect2(q + Vector2(-2, -3), Vector2(1, 1)), Color.WHITE)
	reg.hud(self)

func _draw_b(b: Dictionary, main: Color) -> void:
	var p: Vector2 = b.p.floor()
	var r: float = b.r
	if reg.draw_b(self, b, p, main): return
	var a = (0.4 if b.has("wait") and b.t < b.wait else 1.0) * reg.vela(p)
	var c = Color(main, a)
	match b.k:
		"o":
			draw_circle(p, r + 1, Color(main.darkened(0.5), a))
			draw_circle(p, r, c)
			draw_rect(Rect2(p - Vector2(r * 0.4, r * 0.5), Vector2(1, 1)), Color(1, 1, 1, a))
		"q":
			draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2), Color(main.darkened(0.45), a))
			draw_rect(Rect2(p - Vector2(r - 1, r - 1), Vector2(r - 1, r - 1) * 2), c)
		"t":
			draw_circle(p, r, Color("8ad0f0"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -r * 2.2), p + Vector2(r, 0)]), Color("8ad0f0"))
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(1, 2)), Color.WHITE)
		"s":
			var an: float = b.t * 5
			var pts = PackedVector2Array()
			for i in 8: pts.append(p + Vector2.from_angle(an + TAU * i / 8) * (r * (1.5 if i % 2 == 0 else 0.6)))
			draw_colored_polygon(pts, c)
		"k": draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -7), p + Vector2(6, -7), p + Vector2(0, 8)]), Color(0.97, 0.95, 0.88, a))
		"K": draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 7), p + Vector2(6, 7), p + Vector2(0, -8)]), Color(0.9, 0.87, 0.78, a))
		"d":
			draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color("f5f0e8"))
			Txt.center(self, p - Vector2(-1, 7), str(b.num), Color("8c2f45"))
		"w":
			var w: int = Txt.width(b.s)
			draw_rect(Rect2(p.x - w * 0.5 - 2, p.y - 6, w + 3, 12), Color(main.darkened(0.75), 0.9 * a))
			Txt.draw(self, p - Vector2(w * 0.5, 7), b.s, Color(main, a))
		"f":
			draw_circle(p, r, Color("ff8a3c", a))
			draw_circle(p + Vector2(sin(b.t * 20), -r * 0.8), r * 0.65, Color("ffd98a", a))
		"e":
			draw_colored_polygon(almond(p, r * 2, r, 8), Color(0.95, 0.93, 0.98, a))
			draw_circle(p, r * 0.7, c)
			draw_circle(p, r * 0.3, Color(0, 0, 0, a))
		"n": Txt.center(self, p - Vector2(0, 7), b.get("s", "Z"), c)
		"L":   # il colpo lucido: giallo chiaro, contorno scuro come gli altri, un anello che pulsa
			var pu := absf(sin(b.t * 9.0))
			draw_circle(p, r + 2, Color("5a4210", a))
			draw_circle(p, r + 1, Color("ffd24a", a))
			draw_circle(p, maxf(1.0, r - 1), Color("fff6c8", a))
			draw_rect(Rect2(p - Vector2(r * 0.4, r * 0.5), Vector2(1, 1)), Color(1, 1, 1, a))
			draw_arc(p, r + 4 + pu * 2.0, 0, TAU, 16, Color("ffe9a3", a * (0.35 + 0.4 * pu)), 1.0)
		_:
			draw_circle(p, r, c)
