extends Node2D
## Titolo, pausa, negozi, minigioco dei gettoni, salvataggio, titoli di coda.

const SHOPS := {
	"ufficio": ["DISTRIBUTORE", ["caffe", "caffe", "pillola"]],
	"domenica": ["SEMPREAPERTA", ["panino", "torta", "tagliacarte"]],
	"mare": ["CHIOSCO", ["sale", "lampara", "remo", "salvagente"]],
	"mercato": ["USATO", ["gettone", "liquirizia", "martelletto", "papillon"]],
	"archivio": ["SPACCIO", ["latte", "liquirizia", "gesso", "campanella"]],
	"bianco": ["REPARTO", ["pillola", "latte"]],
	"veglia": ["MELE", ["mela", "espresso"]],
}
const EQ_P := {"tagliacarte": 22, "remo": 36, "salvagente": 30, "martelletto": 52, "papillon": 44, "gesso": 70, "campanella": 60}
const STAFF := ["DREAN", "", "un gioco di", "", "*Simone Pellegrini*", "", "storia e idea originale", "Simone Pellegrini", "", "motore", "Godot Engine 4.5", "", "", "", "ai volenti", ""]

var active := false
var page := ""
var sel := 0
var sel2 := 0
var items: Array = []
var info := ""
var shop_id := ""
var t := 0.0
var black := false
var ctext: Array = []
var cy := 0.0
var msg := ""
var dust: Array = []
var eye_look := Vector2.ZERO
var tit_t := 99.0     # tempo dall'inizio della ricomposizione del nome (99 = già fatta)
var tit_tic := 0
# le foto della DREAN nei titoli di coda (main.foto): [texture, telecamera, ora], poi il testo che scorre
const FOTO := [["cli", "07", "04:16"], ["dom", "14", "04:17"], ["mar", "02", "04:17"], ["mer", "31", "04:17"], ["arc", "04", "04:17"], ["bia", "09", "04:17"], ["tor", "13", "04:17"], ["nuc", "00", "04:17"]]
const FOTO_DUR := 3.6
var cfoto: Array = []
var fi := 0
var ft := 0.0
signal closed
var F = load("res://src/fascicolo.gd").new()

func _ready() -> void:
	F.M = self
	for i in 40: dust.append([Vector2(randf() * 480, randf() * 270), randf()])

func close() -> void:
	active = false
	page = ""

func open_title() -> void:
	active = true
	page = "title"
	items = []
	if G.has_save(): items.append(["Continua", "cont"])
	items.append(["Nuova partita", "new"])
	items.append(["Opzioni", "opt"])
	items.append(["Esci", "quit"])
	sel = 0
	Snd.music("titolo")
	tit_t = 0.0 if int(G.cfg.get("finale_visto", 0)) == 1 else 99.0
	tit_tic = 0

func open_pause() -> void:
	active = true
	page = "pause"
	F.open()

func shop(id: String) -> void:
	shop_id = id
	active = true
	page = "shop"
	sel = 0
	msg = ""
	items = []
	var seen = {}
	for it in SHOPS[id][1]:
		if seen.has(it): continue
		seen[it] = 1
		items.append([it, price(it)])
	if G.main.auto:
		close()
		return
	await closed

func price(it: String) -> int:
	return G.ITEMS[it].p if G.ITEMS.has(it) else EQ_P.get(it, 40)

func save_prompt() -> void:
	active = true
	page = "save"
	sel = 0
	msg = ""
	if G.main.auto:
		close()
		return
	await closed

func credits(extra: String) -> void:
	ctext = []
	for l in extra.split("|"): ctext.append(l.strip_edges())
	ctext.append("")
	ctext.append("")
	ctext.append_array(STAFF)
	cy = 280.0
	_carica_foto()
	active = true
	page = "credits"
	Snd.music("andrea", 2.5)   # sui titoli di coda la canzone di Andrea, con gli strati di chi è stato liberato
	# da qui in poi il titolo ha di nuovo tutte le sue lettere (anche in una partita nuova)
	if int(G.cfg.get("finale_visto", 0)) == 0:
		G.cfg["finale_visto"] = 1
		G.save_cfg()
	if G.main.auto:
		close()
		return
	await closed

## Le foto scattate in questa partita, ingrigite e con le righe, come da una telecamera. Con IL BUIO in fondo
## non c'è più segnale; con LA PORTA, sull'ultima, l'ora passa alle 4:18. Nessuno dice chi le ha fatte.
func _carica_foto() -> void:
	cfoto = []
	fi = 0
	ft = 0.0
	for q in FOTO:
		if not G.fl("foto_" + q[0]): continue
		var img := Image.new()
		if img.load(G.foto_path(q[0])) != OK: continue
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			var riga := 0.82 if y % 2 == 1 else 1.0
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				var l := (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * riga
				img.set_pixel(x, y, Color(l * 0.9, l * 0.95, l * 1.05))
		cfoto.append([ImageTexture.create_from_image(img), q[1], q[2]])
	if not cfoto.is_empty() and G.fl("finale") == 1: cfoto.append([null, "00", ""])

func _draw_foto() -> void:
	var r := Rect2(120, 54, 240, 135)
	var a := clampf(minf(ft / 0.5, (FOTO_DUR - ft) / 0.5), 0.0, 1.0)
	var q: Array = cfoto[fi]
	draw_rect(r.grow(2), Color(0.16, 0.15, 0.2, a))
	if q[0] == null:   # IL BUIO: non c'è più niente da riprendere
		for i in 260: draw_rect(Rect2(r.position + Vector2(randi() % 240, randi() % 135), Vector2(randi_range(1, 3), 1)), Color(1, 1, 1, randf() * 0.5 * a))
		Txt.center(self, r.get_center() - Vector2(0, 4), G.bi("NESSUN SEGNALE", "NO SIGNAL"), Color(0.8, 0.8, 0.85, a))
	else: draw_texture(q[0], r.position, Color(1, 1, 1, a))
	var ora: String = q[2]
	if fi == cfoto.size() - 1 and G.fl("finale") == 2 and ft > FOTO_DUR * 0.55: ora = "04:18"
	Txt.draw(self, r.position + Vector2(5, 4), "CAM " + q[1], Color(0.92, 0.92, 0.95, a * 0.85))
	if ora != "": Txt.draw(self, r.end - Vector2(5 + Txt.width(ora), 13), ora, Color(0.92, 0.92, 0.95, a * 0.85))

# Minigioco: tre occhi, uno solo resta aperto. Segui l'occhio lucido.
var mg := {}
func minigame(_id: String) -> void:
	if G.main.auto:
		G.f["_mg"] = randi() % 2
		return
	active = true
	page = "mg"
	mg = {"pos": [0, 1, 2], "x": [0.0, 1.0, 2.0], "t": 0.0, "swaps": 7 + randi() % 3, "st": "show", "a": 0, "b": 1, "sel": 1}
	await closed

func _mg(dt: float) -> void:
	mg.t += dt
	match mg.st:
		"show":
			if mg.t > 1.6:
				mg.t = 0.0
				mg.st = "swap"
				_mg_pick()
		"swap":
			var d = maxf(0.2, 0.46 - (9 - mg.swaps) * 0.03)
			var k = clampf(mg.t / d, 0, 1)
			mg.x[mg.a] = lerpf(mg.pos[mg.a], mg.pos[mg.b], smoothstep(0, 1, k))
			mg.x[mg.b] = lerpf(mg.pos[mg.b], mg.pos[mg.a], smoothstep(0, 1, k))
			if k >= 1:
				var q = mg.pos[mg.a]
				mg.pos[mg.a] = mg.pos[mg.b]
				mg.pos[mg.b] = q
				mg.swaps -= 1
				mg.t = 0.0
				Snd.sfx("muovi")
				if mg.swaps <= 0: mg.st = "pick"
				else: _mg_pick()
		"pick":
			if G.hit("dx"): mg.sel = (mg.sel + 1) % 3
			if G.hit("sx"): mg.sel = (mg.sel + 2) % 3
			if G.hit("ok"):
				G.f["_mg"] = 1 if mg.pos[0] == mg.sel else 0
				Snd.sfx("sveglio" if G.f["_mg"] else "danno")
				mg.st = "end"
				mg.t = 0.0
		"end":
			if mg.t > 1.3: _done()

func _mg_pick() -> void:
	mg.a = randi() % 3
	mg.b = (mg.a + 1 + randi() % 2) % 3

func _done() -> void:
	close()
	closed.emit()

func _process(dt: float) -> void:
	t += dt
	queue_redraw()
	if not active or G.main.dlg.active and page != "":
		if page != "credits" and page != "mg" and page != "shop" and page != "save": return
	match page:
		"title": _in_title(dt)
		"pause": F.step(dt)
		"opt", "tasti": _in_opt()
		"shop": _in_shop()
		"mg": _mg(dt)
		"save":
			if msg != "":
				if G.hit("ok") or G.hit("occhi"): _done()
			else:
				if G.hit("su") or G.hit("giu") or G.hit("sx") or G.hit("dx"):
					sel = 1 - sel
					Snd.sfx("muovi")
				if G.hit("occhi"): _done()
				elif G.hit("ok"):
					if sel == 0:
						G.save_game()
						Snd.sfx("salva")
						msg = "Salvato."
					else: _done()
		"credits":
			if fi < cfoto.size():
				ft += dt * (3.0 if Input.is_action_pressed("ok") else 1.0)
				if ft >= FOTO_DUR:
					ft = 0.0
					fi += 1
				return
			cy -= dt * (70.0 if Input.is_action_pressed("ok") else 20.0)
			if cy < -ctext.size() * 18.0 - 30: _done()

func _nav(n: int) -> void:
	if G.hit("giu"):
		sel = (sel + 1) % n
		Snd.sfx("muovi")
	if G.hit("su"):
		sel = (sel + n - 1) % n
		Snd.sfx("muovi")

func _in_title(_dt: float) -> void:
	_nav(items.size())
	if G.hit("ok"):
		Snd.sfx("ok")
		match items[sel][1]:
			"cont":
				page = "wait"
				G.main.start_load()
			"new":
				page = "wait"
				G.main.start_new()
			"opt":
				page = "opt"
				msg = "title"
				sel = 0
			"quit": get_tree().quit()

const OPT := ["Musica", "Effetti", "Luminosità", "Schermo intero", "Pixel netti", "Tremolio schermo", "Testo veloce", "Righe di scansione", "Sogno leggero (facile)", "Lingua · Language", "Tasti", "Indietro"]
const LINGUA := 9   # la voce della lingua (scritta in tutte e due: la trova anche chi non legge l'italiano)
const BARRE := ["mus", "sfx", "luce"]
const SI_NO := ["full", "netti", "shake", "fast", "crt", "easy"]
func _in_opt() -> void:
	if page == "tasti":
		_in_tasti()
		return
	_nav(OPT.size())
	var d = int(G.hit("dx")) - int(G.hit("sx"))
	var nb := BARRE.size()
	if sel < nb and d != 0:
		var k: String = BARRE[sel]
		G.cfg[k] = clampf(float(G.cfg[k]) + d * 0.1, 0, 1)
		Snd.apply()
		Snd.sfx("ok")
	elif sel >= nb and sel < nb + SI_NO.size() and (d != 0 or G.hit("ok")):
		var k: String = SI_NO[sel - nb]
		G.cfg[k] = not G.cfg[k]
		if k == "full" or k == "netti": G.apply_cfg()
		Snd.sfx("ok")
	elif sel == LINGUA and (d != 0 or G.hit("ok")):
		G.cambia_lingua()
		Snd.sfx("ok")
	elif sel == OPT.size() - 2 and G.hit("ok"):
		page = "tasti"
		sel2 = 0
		Snd.sfx("ok")
		return
	if G.hit("occhi") or G.hit("menu") or (G.hit("ok") and sel == OPT.size() - 1):
		G.save_cfg()
		Snd.sfx("annulla")
		if msg == "title": open_title()
		else: close()

## I tasti, dalle opzioni del titolo (nel gioco si cambiano dal fascicolo, pagina TASTI).
func _in_tasti() -> void:
	var n: int = G.RIMAPPA.size() + 2
	if G.hit("giu"):
		sel2 = (sel2 + 1) % n
		Snd.sfx("muovi")
	if G.hit("su"):
		sel2 = (sel2 + n - 1) % n
		Snd.sfx("muovi")
	if G.hit("occhi") or G.hit("menu") or (G.hit("ok") and sel2 == n - 1):
		Snd.sfx("annulla")
		page = "opt"
		return
	if G.hit("ok"):
		if sel2 < G.RIMAPPA.size():
			G.attesa = G.RIMAPPA[sel2]
			Snd.sfx("muovi", 1.3)
		else:
			G.tasti_come_prima()
			Snd.sfx("ok")

func _in_shop() -> void:
	_nav(items.size() + 1)
	if G.hit("occhi") or (G.hit("ok") and sel == items.size()):
		Snd.sfx("annulla")
		_done()
		return
	if G.hit("ok"):
		var it: String = items[sel][0]
		if G.EQUIP.has(it) and it in G.bag_eq: msg = "Già preso."
		elif G.ore < items[sel][1]: msg = "Non hai abbastanza ore."
		elif not G.give(it): msg = "Tasche piene."
		else:
			G.ore -= items[sel][1]
			msg = "Grazie."
			Snd.sfx("oggetto")
			return
		Snd.sfx("annulla")

# ------------------------------------------------------------ disegno
func _panel(r: Rect2, c := Color("6a5fa8")) -> void:
	load("res://src/dialogue.gd").panel(self, r, c)

func _opt(p: Vector2, s: String, on: bool, col := Color.WHITE) -> void:
	if on: Txt.draw(self, p - Vector2(11, 0), "►", Color("ffb45c"))
	Txt.draw(self, p, s, col if on else Color(col * 0.68, 1))

func _draw() -> void:
	if black: draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.015, 0.04))
	match page:
		"title", "wait": _draw_title()
		"opt":
			if msg == "title": _draw_title(true)
			else: draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, 0.6))
			_panel(Rect2(130, 30, 220, 212))
			for i in OPT.size():
				var p = Vector2(156, 40 + i * 16)
				_opt(p, G.t(OPT[i]), sel == i)
				if i == LINGUA: Txt.draw(self, Vector2(304 - 30, p.y), G.nome_lingua(), Color("ffb45c"))
				if i < BARRE.size():
					var v: float = G.cfg[BARRE[i]]
					draw_rect(Rect2(270, p.y + 4, 60, 5), Color(0.2, 0.18, 0.3))
					draw_rect(Rect2(270, p.y + 4, 60 * v, 5), Color("ffb45c"))
				elif i < BARRE.size() + SI_NO.size(): Txt.draw(self, Vector2(304, p.y), G.bi("Sì", "Yes") if G.cfg[SI_NO[i - BARRE.size()]] else "No", Color("ffb45c"))
		"tasti":
			if msg == "title": _draw_title(true)
			else: draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, 0.6))
			_panel(Rect2(130, 30, 220, 212))
			var n: int = G.RIMAPPA.size()
			for i in n + 2:
				var p = Vector2(156, 50 + i * 16)
				if i >= n:
					_opt(p, G.t(["Come prima", "Indietro"][i - n]), sel2 == i)
					continue
				var a: String = G.RIMAPPA[i]
				var nome: String = G.nome_az(a)
				_opt(p, nome.substr(0, 1).to_upper() + nome.substr(1), sel2 == i)
				var key: String = G.tasto(a)
				if G.attesa == a: key = "..." if int(t * 3.0) % 2 == 0 else ""
				Txt.draw(self, Vector2(290, p.y), key, Color("ffb45c"))
			Txt.center(self, Vector2(240, 246), G.bi("Premi il tasto nuovo.", "Press the new key.") if G.attesa != "" else G.bi("%s, poi il tasto nuovo · F11 resta per lo schermo", "%s, then the new key · F11 stays for fullscreen") % G.tasto("ok"), Color("8a84a8"))
		"pause": F.draw()
		"shop": _draw_shop()
		"mg": _draw_mg()
		"save": _draw_save()
		"credits":
			draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.015, 0.04))
			if fi < cfoto.size():
				_draw_foto()
				return
			for i in ctext.size():
				var y = cy + i * 18.0
				if y > -20 and y < 280: Txt.center(self, Vector2(240, y).floor(), G.t(ctext[i]), Color("e8e4f4") if i > 0 else Color("ffb45c"), 1)

func _draw_title(dim := false) -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("07060f"))
	for d in dust:
		var p = Vector2(fposmod(d[0].x + sin(t * 0.3 + d[1] * 9) * 12, 480), fposmod(d[0].y - t * (3 + d[1] * 6), 270))
		draw_rect(Rect2(p.floor(), Vector2.ONE), Color(0.72, 0.67, 1, 0.15 + d[1] * 0.4))
	var bk = fposmod(t, 5.2)
	var o = 1.0
	if bk > 4.85: o = absf(bk - 5.025) / 0.175
	var c = Vector2(240, 92)
	var B = G.main.battle
	draw_colored_polygon(B.almond(c, 150, maxf(1.0, 58 * o)), Color("14112a"))
	draw_colored_polygon(B.almond(c, 144, maxf(0.8, 53 * o)), Color("e8e4f4"))
	if o > 0.3:
		eye_look = eye_look.lerp(Vector2(sin(t * 0.7) * 16, sin(t * 0.43) * 5), 0.05)
		var q = c + eye_look
		var r = minf(44.0, 50 * o)
		draw_circle(q, r, Color("4a3fa0"))
		draw_circle(q, r - 3, Color("6a5fd0"))
		for i in 24:
			var a = TAU * i / 24.0 + sin(t * 0.5) * 0.05
			draw_line(q + Vector2.from_angle(a) * 18, q + Vector2.from_angle(a) * (r - 4), Color("8f7fff", 0.55), 1.0)
		draw_circle(q, 17, Color("ff8a3c"))
		draw_circle(q, 15, Color("07060f"))
		draw_rect(Rect2(q + Vector2(-9, -11), Vector2(6, 6)), Color.WHITE)
		# la piccola figura nella pupilla
		draw_rect(Rect2(q + Vector2(-2, -3), Vector2(4, 4)), Color("d9b9a4"))
		draw_rect(Rect2(q + Vector2(-3, 1), Vector2(6, 8)), Color("5b6070"))
	for i in 11:
		var u = -0.85 + i * 0.17
		var a = c + Vector2(u * 150, -58 * o * (1 - u * u))
		draw_line(a, a + Vector2(u * 16, -12 * o), Color("14112a"), 2.0)
		draw_line(a, a + Vector2(u * 16, -12 * o), Color("8a7fc0", 0.6), 1.0)
	if int(G.cfg.get("finale_visto", 0)) >= 1: _nome_intero()
	else:
		var ltr = ["D", "R", "E", "A", "N"]
		for i in 5:
			var p = Vector2(148 + i * 40, 152 + roundf(sin(t * 1.4 + i * 0.7) * 1.6))
			Txt.draw(self, p + Vector2(2, 2), ltr[i], Color("2a2350"), -1, 4)
			Txt.draw(self, p, ltr[i], Color("ffffff") if i < 4 else Color("ff8a3c"), -1, 4)
	if dim:
		draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, 0.55))
		return
	for i in items.size(): _opt(Vector2(208, 206 + i * 14), G.t(items[i][0]), sel == i)
	if items.size() > 0 and items[0][1] == "cont" and sel == 0:
		var s = G.peek_save()
		if not s.is_empty(): Txt.draw(self, Vector2(14, 252), "%s · %s" % [G.t("Dopo" if int(s.f.get("dopo", 0)) else G.CAPS[clampi(int(s.f.get("cap", 0)), 0, 7)]), G.time_str(float(s.time))], Color("6a6488"))
	var aiuto := G.bi("%s conferma · F11 schermo", "%s confirm · F11 fullscreen") % G.tasto("ok")
	Txt.draw(self, Vector2(466 - Txt.width(aiuto), 252), aiuto, Color("4a4668"))

## Dopo un finale le lettere svitate tornano al loro posto. La prima volta si vedono tornare.
const NOME := "ANDREA NORDEN"
const DA_DREAN := {2: 0, 3: 1, 4: 2, 5: 3, 7: 4}   # posto nel nome intero -> lettera di DREAN
func _nome_intero() -> void:
	var T := tit_t
	if page == "title" or page == "opt": tit_t += get_process_delta_time()
	var x0 := 88.0
	var ritorni := 0
	for i in NOME.length():
		var ch := NOME[i]
		if ch == " ": continue
		var bob := roundf(sin(t * 1.4 + i * 0.45) * 1.4)
		var fin := Vector2(x0 + i * 24, 156 + bob)
		var pos := fin
		var sc := 3.0
		var rot := 0.0
		var col := Color("ffffff")
		if DA_DREAN.has(i):
			var j: int = DA_DREAN[i]
			if j == 4: col = Color("ff8a3c")
			var k := smoothstep(0.5, 1.7, T)
			pos = Vector2(148 + j * 40, 152 + roundf(sin(t * 1.4 + j * 0.7) * 1.6)).lerp(fin, k)
			sc = lerpf(4.0, 3.0, k)
		else:
			col = Color("d8cff0")
			var k0 := 1.9 + ritorni * 0.22
			ritorni += 1
			var k := clampf((T - k0) / 0.4, 0.0, 1.0)
			if k <= 0.0: continue
			if k >= 1.0 and tit_tic < ritorni and T < 99.0:
				tit_tic = ritorni
				Snd.sfx("muovi", 0.7 + ritorni * 0.06, 0.6)
			var e := 1.0 - pow(1.0 - k, 3.0)
			pos = fin + Vector2(0, -60 * (1.0 - e))
			rot = TAU * (1.0 - e)
		pos = pos.floor()
		for s in [[Vector2(2, 2), Color("2a2350")], [Vector2.ZERO, col]]:
			if rot == 0.0 and sc == 3.0:
				Txt.draw(self, pos + s[0], ch, s[1], -1, 3)
			else:
				draw_set_transform(pos + s[0] + Vector2(7.5, 10.5) * sc / 3.0, rot, Vector2(sc, sc))
				Txt.draw(self, Vector2(-2.5, -3.5), ch, s[1])
				draw_set_transform(Vector2.ZERO)
	if T < 99.0 and T > 1.9 + ritorni * 0.22 + 0.5:
		tit_t = 99.0
		G.cfg["finale_visto"] = 2
		G.save_cfg()

func _draw_shop() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.01, 0.03, 0.62))
	# uno scontrino
	var n = items.size()
	var h = 112.0 + (n + 1) * 16.0
	var x = 138.0
	var y0 = 20.0
	draw_rect(Rect2(x + 4, y0 + 4, 204, h), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(x, y0, 204, h), Color("f2eee2"))
	for i in 17:
		draw_colored_polygon(PackedVector2Array([Vector2(x + i * 12, y0 + h), Vector2(x + i * 12 + 6, y0 + h + 5), Vector2(x + i * 12 + 12, y0 + h)]), Color("f2eee2"))
		draw_colored_polygon(PackedVector2Array([Vector2(x + i * 12, y0), Vector2(x + i * 12 + 6, y0 - 4), Vector2(x + i * 12 + 12, y0)]), Color("f2eee2"))
	var k = Color("38323a")
	Txt.center(self, Vector2(240, y0 + 6), G.t(SHOPS[shop_id][0]), k)
	for i in 30: draw_rect(Rect2(x + 10 + i * 6.2, y0 + 24, 3, 1), Color(k, 0.5))
	for i in n + 1:
		var y = y0 + 32 + i * 16
		var nm = G.item_name(items[i][0]) if i < n else G.bi("Basta così", "That's all")
		if sel == i: draw_rect(Rect2(x + 12, y + 1, 180, 12), Color(1, 0.82, 0.25, 0.6))
		Txt.draw(self, Vector2(x + 16, y), nm, k)
		if i < n:
			var pr = str(items[i][1])
			var from = x + 20 + Txt.width(nm)
			var to = x + 184 - Txt.width(pr)
			var dx = from
			while dx < to - 4:
				draw_rect(Rect2(floorf(dx), y + 9, 1, 1), Color(k, 0.45))
				dx += 4
			Txt.draw(self, Vector2(to, y), pr, k if G.ore >= items[i][1] else Color("b03a3a"))
	var yy = y0 + 36 + (n + 1) * 16
	for i in 30: draw_rect(Rect2(x + 10 + i * 6.2, yy, 3, 1), Color(k, 0.5))
	Txt.draw(self, Vector2(x + 16, yy + 6), G.bi("ORE IN TASCA", "HOURS IN POCKET"), Color(k, 0.7))
	Txt.draw(self, Vector2(x + 184 - Txt.width(str(G.ore)), yy + 6), str(G.ore), k)
	if sel < n:
		var it = items[sel][0]
		Txt.draw(self, Vector2(x + 16, yy + 24), G.item_desc(it), k)
	Txt.draw(self, Vector2(x + 16, yy + 42), G.t(msg), Color("b03a3a"))

func _draw_save() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.01, 0.03, 0.62))
	if G.fl("cap") == 6 and not G.map.begins_with("rea"):
		_draw_save_cartone()
		return
	var c = Vector2(240, 112)
	for s in [-1, 1]:
		draw_circle(c + Vector2(s * 40, -48), 17, Color("8f6a20"))
		draw_circle(c + Vector2(s * 40, -49), 14, Color("d9a93f"))
		draw_line(c + Vector2(s * 36, 50), c + Vector2(s * 48, 72), Color("8f6a20"), 6.0)
	draw_circle(c, 64, Color("8f6a20"))
	draw_circle(c, 61, Color("d9a93f"))
	draw_circle(c, 52, Color("fbf4da"))
	for i in 12:
		var d = Vector2.from_angle(TAU * i / 12.0)
		draw_line(c + d * (44 if i % 3 else 40), c + d * 48, Color("38323a"), 2.0)
	var tick = 1.0 if msg != "" and G.map.begins_with("rea") else 0.0
	var mins = 17.0 + tick
	draw_line(c, c + Vector2.from_angle(TAU * (4.0 + mins / 60.0) / 12.0 - PI / 2) * 24, Color("38323a"), 4.0)
	draw_line(c, c + Vector2.from_angle(TAU * mins / 60.0 - PI / 2) * 38, Color("38323a"), 3.0)
	if msg != "": draw_line(c, c + Vector2.from_angle(t * 6.0) * 42, Color("c8404f"), 1.0)
	draw_circle(c, 4, Color("c8404f"))
	if msg != "": Txt.center(self, Vector2(240, 196), G.bi("Salvato", "Saved"), Color("ffd98a"))
	else:
		Txt.center(self, Vector2(240, 190), G.bi("Salvare?", "Save?"), Color("e8e4f4"))
		_opt(Vector2(206, 210), G.bi("Sì", "Yes"), sel == 0)
		_opt(Vector2(254, 210), "No", sel == 1)
## Al capitolo VI la sveglia è di cartone: lancette a pennarello che non girano, scritte a mano. Salva lo stesso.
func _draw_save_cartone() -> void:
	var c := Vector2(240, 112)
	var cart := Color("b48a58")
	var scuro := Color("7a5634")
	var penna := Color("2c2018")
	# campanelli: due tondi ritagliati, attaccati con lo scotch
	for s in [-1, 1]:
		var b := c + Vector2(s * 42, -50)
		draw_colored_polygon(_storto(b, 15.0, 9, 3 + s), scuro)
		draw_colored_polygon(_storto(b + Vector2(0, -1), 13.0, 9, 5 + s), cart)
		draw_rect(Rect2(b + Vector2(-3 + s * 6, 8), Vector2(10, 5)), Color("e8deb0"))
		draw_line(c + Vector2(s * 36, 52), c + Vector2(s * 50, 72), scuro, 5.0)
	# il disco, tagliato a forbice
	draw_colored_polygon(_storto(c, 64.0, 26, 1), scuro)
	draw_colored_polygon(_storto(c + Vector2(-1, -1), 61.0, 26, 2), cart)
	for i in 5:   # le onde del cartone ondulato che si vedono sul bordo
		draw_line(c + Vector2(-50 + i * 22, 50 - absf(i - 2) * 8), c + Vector2(-44 + i * 22, 52 - absf(i - 2) * 8), scuro, 1.0)
	draw_colored_polygon(_storto(c, 50.0, 22, 7), Color("e9dfc4"))
	# i numeri: dodici tacche a pennarello, una più lunga dell'altra
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0 + sin(i * 2.3) * 0.04)
		var l := 7.0 + float((i * 5) % 3) * 2.0
		draw_line(c + d * (44.0 - l), c + d * 45.0, penna, 3.0 if i % 3 == 0 else 2.0)
	# le lancette sono disegnate sopra, ferme sulle 4:17
	draw_line(c, c + Vector2.from_angle(TAU * (4.0 + 17.0 / 60.0) / 12.0 - PI / 2) * 24, penna, 5.0)
	draw_line(c, c + Vector2.from_angle(TAU * 17.0 / 60.0 - PI / 2) * 37, penna, 4.0)
	draw_line(c + Vector2.from_angle(TAU * 17.0 / 60.0 - PI / 2) * 37, c + Vector2.from_angle(TAU * 17.0 / 60.0 - PI / 2 + 0.35) * 30, penna, 3.0)
	# il fermacampione in mezzo
	draw_circle(c, 5, Color("6a5020"))
	draw_circle(c + Vector2(-1, -1), 3, Color("d8b048"))
	if msg != "": _a_mano(Vector2(240, 192), G.bi("Salvato", "Saved"), Color("ffd98a"))
	else:
		_a_mano(Vector2(240, 188), G.bi("Salvare?", "Save?"), Color("e8dcc8"))
		_opt(Vector2(206, 210), G.bi("Sì", "Yes"), sel == 0)
		_opt(Vector2(254, 210), "No", sel == 1)

## Un cerchio un po' storto, come tagliato a mano (sempre uguale, non trema).
func _storto(c: Vector2, r: float, n: int, sem: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2.from_angle(a) * (r + sin(a * 3.0 + sem) * 1.6 + sin(a * 7.0 + sem * 2.0) * 0.9))
	return pts

## Scritta a mano: ogni lettera un po' più su o più giù, sempre allo stesso modo.
func _a_mano(c: Vector2, s: String, col: Color) -> void:
	var x := c.x - Txt.width(s) / 2.0
	for i in s.length():
		var dy: int = [0, -1, 1, 0, -2, 1, -1, 2][i % 8]
		Txt.draw(self, Vector2(x, c.y + dy).floor(), s[i], col)
		x += Txt.cw(s[i])

func _draw_mg() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.01, 0.06, 0.9))
	Txt.center(self, Vector2(240, 50), G.bi("Uno è sveglio", "One is awake"), Color("ffb45c"))
	for i in 3:
		var c = Vector2(130 + mg.x[i] * 110, 140 + (sin(mg.x[i] * PI) * 0.0))
		var op: bool = (mg.st == "show" and mg.t < 1.2 and i == 0) or (mg.st == "end")
		draw_colored_polygon(G.main.battle.almond(c, 42, 22 if op else 3), Color("e8e4f4"))
		if op:
			draw_circle(c, 14, Color("6a5fd0") if i == 0 else Color("555060"))
			draw_circle(c, 6, Color.BLACK)
	if mg.st == "pick" or mg.st == "end": Txt.center(self, Vector2(130 + mg.sel * 110, 176), "▲", Color("ffb45c"))
	if mg.st == "pick": Txt.center(self, Vector2(240, 215), G.bi("Quale?", "Which?"), Color.WHITE)
