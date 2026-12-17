extends Node2D
## Dialoghi: legge gli script in res://data/script/*.txt (vedi GUIDA.md per la sintassi) e li esegue.

const CHARS := {
	"ivo": ["Ivo", "cfd2d8", 0.85], "brace": ["Brace", "ff8a3c", 1.05], "quiete": ["Direttrice Quiete", "cfc3e6", 1.2], "dario": ["Dario", "9fd07f", 1.0],
	"nives": ["Nives", "8fc0f0", 0.95], "lucilla": ["Lucilla", "5fe0d0", 1.4], "fermo": ["Marzio Fermo", "b8b8c8", 0.65], "olmo": ["Olmo", "e0b070", 0.7],
	"clara": ["Clara", "ff7f7a", 1.35], "bruna": ["Bruna", "7fa8e0", 0.8], "pim": ["Pim", "ffe9a3", 1.7], "zeno": ["Zeno Lotto", "c88af0", 0.95],
	"usura": ["Madama Usura", "e08ac0", 0.9], "gregorio": ["Gregorio", "a88ae0", 0.55], "prof": ["La Professoressa", "d0bcae", 1.1], "tullia": ["Tullia", "f0f4f8", 0.9],
	"norden": ["Augusto Norden", "e0a0a0", 0.6], "andrea": ["Andrea", "ffd9a0", 1.6], "ivo2": ["Ivo", "cfd2d8", 0.8], "dario2": ["Dario", "9fd07f", 1.0],
	"milo": ["Milo", "ffd060", 1.6], "uomo": ["Uomo", "b0c4e0", 0.9], "donna": ["Donna", "f0a8c0", 1.2], "bimbo": ["Bambino", "80d0f0", 1.6],
	"vecchia": ["Signora", "c8b8e8", 1.1], "vecchio": ["Vecchio", "c8c8a0", 0.75], "impiegato": ["Impiegato", "a8c0e8", 1.0], "impiegata": ["Impiegata", "d8c8b8", 1.15],
	"guardia": ["Guardia", "8fd8e8", 0.6], "infermiera": ["Infermiera", "d8f0f8", 1.25], "mercante": ["Mercante", "e0a050", 0.8], "bagnante": ["Bagnante", "ff9f8f", 1.0],
	"dormiente": ["Dormiente", "b8b0b8", 0.8], "ricca": ["Signora Velluti", "f0d88a", 1.15], "usciere": ["L'Usciere", "d8b0e0", 0.7], "dente": ["Dente", "f2efe0", 1.8],
	"nessuno": ["Nessuno", "8a7fb0", 0.5], "voce": ["Interfono", "8fe0d8", 1.25], "sonno": ["Il Sonno", "b8acff", 0.45],
	# prologo, nella stanza sette: gli stessi colori di Andrea e di Norden, nessuno lo dice
	"drea": ["Drea", "ffd9a0", 1.6], "papa": ["Papà", "e0a0a0", 0.75],
}
signal advanced

var labels := {}
var active := false
var showing := false
var who := ""
var lines: PackedStringArray
var total := 0
var shown := 0.0
var choosing := false
var opts: Array = []
var sel := 0
var prompt_only := false
var card := ""
var card2 := ""
var card_a := 0.0
var faces := {}
var gen := 0
var blip_t := 0.0
var pulito := ""        # il testo del riquadro senza marcatori, per sapere dove cade la punteggiatura
var fini := {}          # indici dell'ultima lettera di ogni riga (lì dopo c'è un a capo, cioè uno spazio)
var pausa_t := 0.0      # pausa sulla punteggiatura
var apre := 0.0         # il riquadro che si apre (0 → 1 in pochi centesimi)
var via_t := 1.0        # da quanto il riquadro è chiuso: si riapre con l'animazione solo dopo una vera pausa
var stat := {"words": 0, "lines": 0}
var registro: Array = []   # solo nei test: [chi, frase]
var etichetta := ""        # l'etichetta che si sta eseguendo: serve a trovare la traduzione giusta (G.t)
var non_tradotte := {}     # solo nei test in inglese: frasi rimaste uguali all'italiano

func _ready() -> void:
	var dir = "res://data/script"
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".txt"): _parse(FileAccess.get_file_as_string(dir + "/" + fn), fn)

func _parse(src: String, fn: String) -> void:
	var cur = ""
	for raw in src.split("\n"):
		var l = raw.strip_edges()
		if l == "" or l.begins_with("//"): continue
		if l.begins_with("::"):
			cur = l.substr(2).strip_edges()
			if labels.has(cur): push_error("Etichetta doppia: %s (%s)" % [cur, fn])
			labels[cur] = []
		elif cur != "":
			labels[cur].append(l)

func stop() -> void:
	gen += 1
	active = false
	showing = false
	choosing = false
	card = ""

# ------------------------------------------------------------ esecuzione
func run(label: String) -> void:
	if not labels.has(label):
		push_error("Etichetta mancante: " + label)
		return
	var outer = not active
	active = true
	var my = gen
	await _exec(label, my)
	if my != gen: return
	if outer:
		active = false
		showing = false

## Sezioni: righe prima del primo '--' sempre eseguite; ogni '--' è una visita diversa;
## dopo '~~' ogni riga è una chiusura (una volta sola; a rotazione se non ci sono '--'); dopo '==' righe eseguite sempre alla fine.
func _sezioni(label: String) -> Array:
	var src: Array = labels[label]
	if "--" not in src and "~~" not in src: return src
	var pre: Array = []
	var sez: Array = []
	var chi: Array = []
	var fin: Array = []
	var st := 0
	for l in src:
		if l == "--":
			st = 1
			sez.append([])
		elif l == "~~": st = 2
		elif l == "==": st = 3
		elif st == 0: pre.append(l)
		elif st == 1: sez[-1].append(l)
		elif st == 2: chi.append(l)
		else: fin.append(l)
	# se una condizione in testa porta altrove, la visita non conta
	for l in pre:
		if l.begins_with("if ") and l.find("->") > 0 and l.find("|") < 0 and G.cond(l.substr(3, l.find("->") - 3)): return pre
		if l.begins_with("if ") and l.ends_with("| end") and G.cond(l.substr(3, l.find("|") - 3)): return pre
	var n := G.fl("n_" + label)
	G.f["n_" + label] = n + 1
	var corpo: Array = []
	if n < sez.size(): corpo = sez[n]
	else:
		# chiusure, una volta ciascuna; poi, se è una persona, gesti (:: gesti_<zona>) invece di ripetere le parole
		var k := n - sez.size()
		var gs: Array = _gesti(sez, chi)
		if k < chi.size() or (gs.is_empty() and chi.size() > 0): corpo = [chi[k % chi.size()]]
		elif gs.size() > 0:
			# il conto è della persona in quel posto: tutte le sue etichette lo condividono
			var kg: String = "n_g_%s_%s" % [_chi, G.map]
			corpo = [gs[(G.fl(kg) + absi(kg.hash())) % gs.size()]]
			G.f[kg] = G.fl(kg) + 1
		elif sez.size() > 0: corpo = sez[-1]
	return pre + corpo + fin

## Gesti della zona, per chi ha finito le cose da dire. Niente per cartelli e interfoni.
var _chi := ""
func _gesti(sez: Array, chi: Array) -> Array:
	var chi_parla := ""
	var tutte: Array = chi.duplicate()
	for s in sez: tutte.append_array(s)
	for l in tutte:
		var t: String = l.substr(l.find("|") + 1).strip_edges() if l.begins_with("if ") and l.find("|") > 0 else l
		var c := t.find(":")
		if c > 0 and CHARS.has(t.substr(0, c)) and t.substr(0, c) not in ["ivo", "ivo2", "voce"]:
			chi_parla = t.substr(0, c)
			break
	if chi_parla == "": return []
	_chi = chi_parla
	var zona := G.map.get_slice("_", 0)
	if zona not in ["dom", "mar", "mer", "arc", "bia", "tor", "rea", "nuc", "cli"]: zona = "veglia"
	if zona == "veglia" and G.fl("cap") >= 6 and chi_parla not in ["nives", "brace", "quiete"]: zona = "tor"
	return labels.get("gesti_" + zona, [])

func _exec(label: String, my: int) -> void:
	var L: Array = _sezioni(label)
	var lab := label
	var i = 0
	while i < L.size():
		if my != gen: return
		var l: String = L[i]
		i += 1
		etichetta = lab
		if l.begins_with("?"):
			var os: Array = []
			while i < L.size() and L[i].begins_with(">"):
				var o: String = L[i].substr(1).strip_edges()
				i += 1
				var a = o.rfind("->")
				var txt = o.substr(0, a).strip_edges()
				var tgt = o.substr(a + 2).strip_edges()
				var c = ""
				if txt.begins_with("["):
					c = txt.substr(1, txt.find("]") - 1)
					txt = txt.substr(txt.find("]") + 1).strip_edges()
				if G.cond(c): os.append([txt, tgt])
			var p = l.substr(1).strip_edges()
			var names: Array = os.map(func(x): return x[0])
			var k: int = await choose(p, names)
			if my != gen: return
			var t: String = os[k][1]
			if t == "_": continue
			L = _sezioni(t)
			lab = t
			i = 0
			continue
		var r = await _cmd(l, my)
		if my != gen: return
		if r is String:
			if r == "end": return
			if r != "":
				if not labels.has(r):
					push_error("Etichetta mancante: " + r)
					return
				L = _sezioni(r)
				lab = r
				i = 0

func _cmd(l: String, my: int):
	if l.begins_with("->"): return l.substr(2).strip_edges()
	if l.begins_with("- "):
		await say("", l.substr(2))
		return ""
	var colon = l.find(":")
	if colon > 0 and CHARS.has(l.substr(0, colon)):
		await say(l.substr(0, colon), l.substr(colon + 1).strip_edges())
		return ""
	var sp = l.find(" ")
	var c = l if sp < 0 else l.substr(0, sp)
	var a = "" if sp < 0 else l.substr(sp + 1).strip_edges()
	var w = a.split(" ", false)
	var M = G.main
	match c:
		"end": return "end"
		"if":
			var ar = a.find("->")
			var pi = a.find("|")
			if pi >= 0 and (ar < 0 or pi < ar):
				if G.cond(a.substr(0, pi)): return await _cmd(a.substr(pi + 1).strip_edges(), my)
			elif ar >= 0:
				if G.cond(a.substr(0, ar)): return a.substr(ar + 2).strip_edges()
		"call": await _exec(a, my)
		"set": G.f[w[0]] = int(w[1]) if w.size() > 1 else 1
		"add": G.f[w[0]] = G.fl(w[0]) + int(w[1])
		"sospetto": G.f["sospetto"] = clampi(G.fl("sospetto") + int(w[0]), 0, 100)
		"ore":
			G.ore = maxi(0, G.ore + int(w[0]))
			if int(w[0]) > 0: Snd.sfx("oggetto")
		"give":
			Snd.sfx("oggetto")
			if G.give(w[0]): await say("", "%s." % G.item_name(w[0]))
			else: await say("", G.bi("%s. Non mi ci sta.", "%s. No room for it.") % G.item_name(w[0]))
		"nota":
			if a not in G.notes: G.notes.append(a)
		"maxhp":
			G.maxhp += int(w[0])
			G.hp = G.maxhp
			Snd.sfx("cura")
			await say("", G.bi("Veglia massima +%d.", "Max Waking +%d.") % int(w[0]))
		"heal": G.heal(999 if w[0] == "full" else int(w[0]))
		"battle":
			showing = false
			var r: String = await M.fight(w[0])
			if my != gen: return "end"
			G.f["_r"] = 1 if r == "wake" else 2
		"warp":
			showing = false
			var q = a.split(":")
			await M.warp(q[0].strip_edges(), q[1].strip_edges())
		"load":   # come warp ma lascia l'occhio chiuso
			showing = false
			var q = a.split(":")
			M.world.load_map(q[0].strip_edges(), q[1].strip_edges())
		"sogno":   # sogno mappa:segno chiave|TITOLO|Sottotitolo
			showing = false
			var pz = a.split("|")
			var h = pz[0].strip_edges().split(" ", false)
			var mm = h[0].split(":")
			await M.sogno.scendi(mm[0], mm[1], h[1], pz[1].strip_edges() if pz.size() > 1 else "", pz[2].strip_edges() if pz.size() > 2 else "")
		"risveglio":
			showing = false
			var mm = a.split(":")
			await M.sogno.risali(mm[0].strip_edges(), mm[1].strip_edges())
		"spot":   # spot mappa:segno [hide]  lo spot delle Andrelline, che finisce dentro la TV di quella mappa (prologo)
			showing = false
			var mm = w[0].split(":")
			await M.spot.play(mm[0].strip_edges(), mm[1].strip_edges(), w.size() > 1 and w[1] == "hide")
		"ivo":    # ivo hide / ivo show  (la bambina che si mette a letto: la si vede nel lettino, non in piedi)
			if M.world.player: M.world.player.visible = a != "hide"
		"luogo": M.world.name_t = 3.0   # il nome del posto in alto, di nuovo (dopo un'apertura d'occhi)
		"amb": Snd.amb(a)
		"music": Snd.music(a)
		"pitch": Snd.pitch(float(w[0]))
		"sfx": Snd.sfx(a)
		"shake": M.world.shake = 6.0 if w.size() == 0 else float(w[0])
		"glitch":
			M.glitch = 1.0 if w.size() == 0 else float(w[0])
			Snd.sfx("glitch")
		"wait":
			showing = false
			if not M.auto: await get_tree().create_timer(float(w[0])).timeout
		"eye":
			showing = false
			await M.eye(w[0] == "open", 0.5 if w.size() < 2 else float(w[1]))
		"title": await title_card(a)
		"refresh": M.world.refresh()
		"face": M.world.face(w[0], w[1])
		"walk":
			showing = false
			await M.world.walk(w[0], int(w[1]), int(w[2]))
		"emote": await M.world.emote(w[0], w[1] if w.size() > 1 else "!")
		"shop":
			showing = false
			await M.menu.shop(w[0])
		"gioco":
			showing = false
			await M.menu.minigame(w[0])
		"savemenu":
			showing = false
			await M.menu.save_prompt()
		"autosave":
			G.save_game()
		"foto": await M.foto(a)   # una foto della DREAN, per i titoli di coda
		"credits":
			showing = false
			await M.menu.credits(a)
		"totitle":
			M.to_title()
			return "end"
		"level":
			var s: String = G.add_wake(int(w[0]))
			if s != "": await say("", s)
		_: push_error("Comando sconosciuto: " + l)
	return ""

# ------------------------------------------------------------ interfaccia
func say(speaker: String, text: String) -> void:
	var orig := text
	text = G.con_tasti(G.t(text, etichetta))   # in inglese la frase tradotta; {occhi} -> il tasto che c'è adesso
	if G.main.auto and G.en() and text == G.con_tasti(orig) and orig.length() > 4: non_tradotte[orig] = true
	stat.words += text.split(" ").size()
	stat.lines += 1
	if G.main.auto: registro.append([speaker, text])
	who = speaker
	var all: PackedStringArray = Txt.wrap(text, 440 if speaker == "" else 376)
	var i = 0
	active = true
	var my = gen
	while i < all.size():
		lines = all.slice(i, i + 4)
		i += 4
		_pulisci()
		shown = 0.0
		showing = true
		await advanced
		if my != gen: return

func choose(text: String, options: Array) -> int:
	var my = gen
	if text != "":
		who = ""
		var k = text.find(":")
		if k > 0 and CHARS.has(text.substr(0, k)):
			who = text.substr(0, k)
			text = text.substr(k + 1).strip_edges()
		lines = Txt.wrap(G.con_tasti(G.t(text, etichetta)), 440 if who == "" else 376)
		_pulisci()
		shown = 0.0
		showing = true
	opts = options.map(func(o): return G.t(o, etichetta))   # a schermo tradotte; i test scelgono sulle parole italiane (options)
	sel = 0
	active = true
	choosing = true
	if G.main.auto:
		await get_tree().process_frame
		choosing = false
		for q in G.main.picks: for i in options.size(): if options[i].contains(q): return i
		return randi() % options.size()
	await advanced
	if my != gen: return 0
	choosing = false
	return sel

func _pulisci() -> void:
	pulito = ""
	fini = {}
	for s in lines:
		pulito += Txt.clean(s)
		fini[pulito.length() - 1] = true
	total = pulito.length()
	pausa_t = 0.0

func title_card(a: String) -> void:
	showing = false
	var q = a.split("|")
	card = G.t(q[0].strip_edges(), etichetta)
	card2 = G.t(q[1].strip_edges(), etichetta) if q.size() > 1 else ""
	if G.main.auto:
		card = ""
		return
	card_a = 0.0
	Snd.sfx("nota", 0.75)
	var tw = create_tween()
	tw.tween_property(self, "card_a", 1.0, 0.9)
	tw.tween_interval(1.9)
	tw.tween_property(self, "card_a", 0.0, 0.7)
	await tw.finished
	card = ""

func _process(dt: float) -> void:
	queue_redraw()
	if showing:
		apre = move_toward(apre, 1.0, dt / 0.09)
		via_t = 0.0
	else:
		via_t += dt
		if via_t > 0.15: apre = 0.0
	if not showing and not choosing: return
	if G.main.auto and showing and not choosing:
		advanced.emit()
		return
	var done = shown >= total
	if not done and pausa_t > 0.0: pausa_t -= dt
	elif not done:
		var svelto: bool = Input.is_action_pressed("occhi")
		var sp = 160.0 if svelto else (110.0 if G.cfg.fast else 48.0)
		var b := int(shown)
		shown += dt * sp
		if not svelto:   # un respiro dopo il punto, meno dopo la virgola (chi tiene X per far presto non aspetta)
			for i in range(b, mini(int(shown), total - 1)):
				var p: float = Txt.pausa_dopo(pulito[i], " " if fini.has(i) else pulito[i + 1])
				if p > 0.0:
					shown = i + 1
					pausa_t = p * (0.5 if G.cfg.fast else 1.0)
					break
		blip_t -= dt
		if blip_t <= 0 and who != "":
			blip_t = 0.06
			Snd.sfx("blip", CHARS[who][2] * randf_range(0.94, 1.06), 0.5)
		elif blip_t <= 0:
			blip_t = 0.07
			Snd.sfx("blip", 0.5, 0.22)
	if choosing:
		if G.hit("giu"):
			sel = (sel + 1) % opts.size()
			Snd.sfx("muovi")
		if G.hit("su"):
			sel = (sel + opts.size() - 1) % opts.size()
			Snd.sfx("muovi")
		if G.hit("ok"):
			if shown < total: shown = total
			else:
				Snd.sfx("ok")
				advanced.emit()
	elif G.hit("ok"):
		if not done: shown = total
		else: advanced.emit()
	elif done and Input.is_action_pressed("occhi") and Input.is_action_pressed("menu"):
		advanced.emit()

func face_tex(id: String) -> Texture2D:
	if id == "ivo": id = G.ivo_face()
	if id == "drea": id = "andrea"
	if not faces.has(id):
		var p = "res://assets/faces/%s.png" % id
		faces[id] = load(p) if ResourceLoader.exists(p) else null
	return faces[id]

static func panel(ci: CanvasItem, r: Rect2, acc: Color, bg := Color(0.035, 0.03, 0.065, 0.95)) -> void:
	ci.draw_rect(r, bg)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), acc)
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(acc, 0.45))
	for x in [r.position.x, r.end.x - 1]:
		ci.draw_rect(Rect2(x, r.position.y, 1, 7), acc)
		ci.draw_rect(Rect2(x, r.end.y - 7, 1, 7), Color(acc, 0.45))

func _draw() -> void:
	if card != "":
		draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.015, 0.04, card_a))
		Txt.center(self, Vector2(240, 108), card, Color(1, 1, 1, card_a), 2)
		Txt.center(self, Vector2(240, 142), card2, Color(1, 0.7, 0.36, card_a))
		draw_line(Vector2(240 - 90 * card_a, 136), Vector2(240 + 90 * card_a, 136), Color(1, 0.7, 0.36, card_a * 0.7))
		return
	if showing:
		var acc = Color("8a86a8")
		var x = 22.0
		if who != "":
			acc = Color(CHARS[who][1])
			x = 88.0
		if apre < 1.0: draw_set_transform(Vector2(0, roundf((1.0 - apre) * 7.0)))   # si apre salendo di qualche pixel
		panel(self, Rect2(8, 192, 464, 72), acc)
		if who != "":
			var t = face_tex(who)
			draw_rect(Rect2(14, 198, 60, 60), Color(acc, 0.14))
			if t: draw_texture(t, Vector2(16, 200 + (sin(Time.get_ticks_msec() * 0.02) * 0.8 if shown < total else 0.0)).floor())
			var n: String = G.t(CHARS[who][0])
			var w: int = Txt.width(n) + 12
			draw_rect(Rect2(14, 180, w, 14), Color(0.035, 0.03, 0.065, 0.95))
			draw_rect(Rect2(14, 180, w, 1), acc)
			Txt.draw(self, Vector2(20, 180), n, acc)
		var left = int(shown)
		var mode = [false, false, false]
		var col = Color.WHITE if who != "" else Color("c9c4dd")
		for i in lines.size():
			var len: int = Txt.clean(lines[i]).length()
			Txt.draw(self, Vector2(x, 199 + i * 15), lines[i], col, mini(left, len), 1, mode)
			left -= len
			if left <= 0: break
		if shown >= total and not choosing:
			Txt.draw(self, Vector2(458, 250 + roundf(sin(Time.get_ticks_msec() * 0.006))), "▼", acc)
		draw_set_transform(Vector2.ZERO)
	if choosing:
		var w = 60
		for o in opts: w = maxi(w, Txt.width(o))
		var h = opts.size() * 15 + 10
		var y = (188.0 if showing else 150.0) - h
		var r = Rect2(466 - w - 30, y, w + 30, h)
		panel(self, r, Color("ffb45c"))
		for i in opts.size():
			if i == sel:
				draw_rect(Rect2(r.position.x + 2, y + 4 + i * 15, r.size.x - 4, 14), Color(1, 0.7, 0.36, 0.16))
				Txt.draw(self, Vector2(r.position.x + 8, y + 5 + i * 15), "►", Color("ffb45c"))
			Txt.draw(self, Vector2(r.position.x + 20, y + 5 + i * 15), opts[i], Color.WHITE if i == sel else Color("a8a4bc"))
