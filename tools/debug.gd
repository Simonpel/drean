extends Node
## Verifiche automatiche (solo build di debug).
##   Godot --headless --path . -- --debug=check      controlla mappe, dialoghi, nemici
##   Godot --headless --path . -- --debug=battles    simula tutti gli scontri e i pattern
##   Godot --headless --path . -- --debug=story      esegue tutte le etichette di dialogo
##   Godot --path . -- --debug=shot:mappa:segno:cap:file   schermata
var arg := ""
var err := 0

func _ready() -> void:
	G.SAVE = "user://test_save.json"   # i test non toccano i salvataggi veri...
	G.CFG = "user://test_config.json"  # ...né le impostazioni
	G.cfg["tasti"] = {}   # i test premono Z, X, C: se l'utente ha cambiato i tasti, qui valgono quelli di partenza
	G.applica_tasti()
	G.cfg["lingua"] = OS.get_environment("DREAN_LINGUA") if OS.get_environment("DREAN_LINGUA") in ["it", "en"] else "it"   # DREAN_LINGUA=en: il test gira in inglese
	G.carica_lingua()
	seed(7)
	run.call_deferred()

func bad(s: String) -> void:
	err += 1
	print("ERRORE: ", s)

func run() -> void:
	var p = arg.split(":")
	match p[0]:
		"check": check()
		"lingua":   # lingua[:cartella]  quante frasi sono tradotte in inglese, cosa manca, righe che non tornano; con una cartella scrive il modello da tradurre
			var L = load("res://src/lingua.gd")
			if p.size() > 1: L.modello(arg.substr(7).replace("|", ":"))
			var r: Dictionary = L.costruisci("en")
			print("lingua en: %d frasi su %d, %d voci nel dizionario" % [r.fatte, r.totali, r.tr.size()])
			for e in r.errori: bad(e)
			for m in r.mancano: print("manca: ", m)
			if r.mancano.size() > 0: bad("%d etichette senza traduzione" % r.mancano.size())
		"battles": await battles()
		"story": await story()
		"path": await path()
		"balance": balance()
		"shot":
			await shot(p)
			return
		"regole":   # regole:cartella[:boss]  ogni boss con la sua regola in azione, tasti veri guidati dal bot
			await regole(p)
			return
		"bshot":
			await bshot(p)
			return
		"chiusi":   # chiusi:cartella  (12/12) le regole nuove a occhi chiusi coi tasti veri: barca, carretti, bambino, nebbia
			await chiusi(p[1])
			get_tree().quit(1 if err else 0)
			return
		"novita":   # novita:cartella  (12/12) le idee prese da Mother: Dario, scatole, sopralluoghi, Sonno, fiato, foto nei titoli
			await novita(p[1])
			get_tree().quit()
			return
		"tshot":   # tshot:file[:finale_visto[:secondi]]
			if p.size() > 2: G.cfg["finale_visto"] = int(p[2])
			G.main.menu.open_title()
			await wait(float(p[3]) if p.size() > 3 else 1.5)
			snap(p[1])
			print("finale_visto ", G.cfg.finale_visto)
			get_tree().quit()
			return
		"lucido":  # il colpo lucido: battuto al momento giusto dà una carica, troppo presto no; le cariche si spendono su Parla e Sveglia
			G.new_game()
			var B = G.main.battle
			B.E = load("res://data/enemies.gd").DATA["nonna"]
			B.eid = "nonna"
			B._setup()
			for prova in [[0.05, true], [0.35, false], [-1.0, false]]:
				B._begin("vuoto:dur=99")
				B.cariche = 0
				var b: Dictionary = B.sp(B.pup[0] + Vector2(-60, 0), Vector2(100, 0), 4)
				b.lux = true
				b.k = "L"
				var chiuso := false
				var hp0 := G.hp
				for i in 120:
					var arrivo: float = (B.pup[0].x - b.p.x - b.r - B.PR) / 100.0
					B.bot_blink = prova[0] >= 0.0 and not chiuso and arrivo <= prova[0]
					if B.bot_blink: chiuso = true
					B._dodge(1.0 / 60.0, true)
				var ok: bool = (B.cariche == 1) == prova[1]
				print("chiusi %.2f s prima: cariche=%d colpito=%s %s" % [prova[0], B.cariche, B.bot_hits > 0, "ok" if ok else "SBAGLIATO"])
				if not ok: bad("lucido %s" % [prova])
				B.bot_hits = 0
			B.cariche = 2
			B.luc = 20
			B.mood = ["", "x"]
			B.E = B.E.duplicate()
			B.E.acts = {"x": ["Prova", "giusto", "sbagliato"]}
			G.main.auto = true
			await B._act("x")
			print("dopo Parla: luc=%d cariche=%d" % [B.luc, B.cariche])
			if B.cariche != 1 or B.luc != 20 + int(B._luc()) + int(B.CARICA): bad("carica su Parla")
			if p.size() > 1:   # lucido:file.png  una schermata con un colpo lucido e due cariche
				G.main.auto = false
				G.main.mode = "battle"
				B.visible = true
				B._begin("rain:rate=.4,sp=60")
				B.state = "dodge"
				B.open_amt = 1.0
				B.cariche = 2
				for i in 40: B._dodge(1.0 / 60.0, true)
				var lb: Dictionary = B.sp(B.pup[0] + Vector2(-34, -10), Vector2(0, 0), 4)
				lb.lux = true
				lb.k = "L"
				await wait(0.5)
				snap(p[1])
		"conta":  # conta:cartella  le stelle con Andrea, coi tasti veri: una svista apposta, poi tutte a tempo
			G.new_game()
			G.f["cap"] = 7
			G.main.menu.close()
			G.main.mode = "world"
			G.main.world.load_map("nuc_mare", "1")
			var B = G.main.battle
			var fine := [""]
			(func(): fine[0] = await G.main.fight("conta")).call()
			var foto := 0
			var sbaglio := true
			var t0 := Time.get_ticks_msec()
			while fine[0] == "" and Time.get_ticks_msec() - t0 < 60000:
				await get_tree().process_frame
				if B.state != "conta": continue
				var cur = null
				for s in B.stelle: if s.st == 0: cur = s
				if cur != null:
					var d: float = cur.beat - B.conta_t
					if sbaglio and d < 0.7 and d > 0.5:
						await tap("occhi", 0.05)
						sbaglio = false
						await wait(0.3)
						snap("%s/c_svista.png" % p[1])
					elif not sbaglio and absf(d) < 0.03:
						if foto < 2:
							snap("%s/c%d.png" % [p[1], foto])
							foto += 1
						await tap("occhi", 0.05)
						await wait(0.1)
						if B.contate == 5: snap("%s/c_cinque.png" % p[1])
			print("conta finita: ", fine[0], " contate ", B.contate, " hp ", G.hp, "/", G.maxhp, " svegli ", G.fl("svegli"))
			if fine[0] != "wake" or B.contate != 9: bad("conta")
		"strati":  # la canzone di Andrea: quanti strati suonano con quali persone liberate
			for fl in [[], ["olmo_sveglio"], ["olmo_sveglio", "bruna_sveglia", "zeno_amico", "gregorio_amico", "tullia_viva"]]:
				G.f = {}
				for q in fl: G.f[q] = 1
				Snd.now = ""
				Snd.music("andrea", 0.1)
				await wait(1.0)
				var pl: AudioStreamPlayer = Snd.mus[Snd.cur]
				var n: int = pl.stream.stream_count if pl.stream is AudioStreamSynchronized else -1
				print("strati liberati=%d flussi=%d suona=%s pos=%.2f" % [fl.size(), n, pl.playing, pl.get_playback_position()])
				if n != fl.size() + 1 or not pl.playing: bad("strati")
			Snd.strato_solo("bruna")
			await wait(0.5)
			print("solo suona=", Snd.solo.playing)
		"svshot":  # svshot:cap:file[:salvato]  la sveglia del salvataggio
			G.new_game()
			G.f["cap"] = int(p[1])
			G.main.mode = "world"
			G.main.world.load_map("casa", "S")
			G.main.menu.save_prompt()
			if p.size() > 3: G.main.menu.msg = "Salvato."
			await wait(0.6)
			snap(p[2])
			get_tree().quit()
			return
		"play":
			await play(p)
			return
		"nemici":   # nemici:cartella  i nemici sulla mappa: fermi nella loro ombra, quando vedono Ivo, a occhi chiusi
			G.new_game()
			G.f["cap"] = 1
			G.f["sa_occhi"] = 1
			G.main.menu.close()
			G.main.mode = "world"
			var W = G.main.world
			W.load_map("dom_piazza", "1")
			var en = W.get_ent("E")
			W.player.position = en.position + Vector2(-150, -60)
			await wait(1.2)
			snap(p[1] + "/n1_fermo.png")
			W.player.position = en.position + Vector2(-66, -12)
			await wait(0.3)
			snap(p[1] + "/n2_vede.png")
			W.player.position = en.position + Vector2(-70, -12)
			W.force_eyes = true
			await wait(0.7)
			snap(p[1] + "/n3_occhi_chiusi.png")
			get_tree().quit()
			return
		"teaser":   # il teaser: da registrare con --write-movie (vedi tools/teaser.gd)
			add_child(load("res://tools/teaser.gd").new())
			return
		"feel":   # la sensazione di gioco: misure e schermate coi tasti veri (vedi tools/feel.gd)
			var fe = load("res://tools/feel.gd").new()
			fe.arg = p[1] if p.size() > 1 else "user://feel"
			add_child(fe)
			return
		"trailer", "cartelli":   # le riprese e i cartelli del trailer, da montare in DaVinci Resolve (vedi tools/trailer.gd e tools/trailer.ps1)
			var tr = load("res://tools/trailer.gd").new()
			tr.arg = arg
			add_child(tr)
			return
		"clip", "verticale", "sticker":   # i video verticali per i social e gli sticker 8x (vedi tools/clip.gd e tools/clip.ps1)
			var c = load("res://tools/clip.gd").new()
			c.arg = arg
			add_child(c)
			return
		"inizio":   # inizio = il prologo nella stanza sette e lo spot, in automatico;  inizio:cartella = coi tasti veri e schermate
			if p.size() > 1:
				await inizio_tasti(p[1])
				return
			await inizio()
		"mappe":
			mappe(p)
			get_tree().quit()
			return
		"lint": lint()
		"ripeti": await ripeti()
		"vicoli": vicoli()
		"ponte":
			await ponte(p)
			return
		"salva": await salva()
		"dopo": await dopo()
		"scimmia": await scimmia(p)
		"boss":
			await boss(p)
			return
		"pausa":
			G.new_game()
			G.main.menu.close()
			G.main.mode = "world"
			G.main.world.load_map("strada", "1")
			await wait(0.8)
			var su := 0
			var giu := 0
			for i in 25:
				await tap("menu", 0.02 + randf() * 0.08)
				await wait(0.3)
				if G.main.menu.page == "pause": su += 1
				await tap("menu" if i % 2 else "occhi", 0.02 + randf() * 0.08)
				await wait(0.3)
				if G.main.menu.page == "": giu += 1
			print("pausa aperta ", su, "/25 chiusa ", giu, "/25")
			get_tree().quit()
			return
		"sogno":
			G.new_game()
			G.main.menu.close()
			G.main.mode = "world"
			G.main.world.load_map("sala_veli", "W")
			await wait(0.5)
			G.main.lid.set_shader_parameter("aperto", 0.0)
			var q := p[2].split("=")
			G.main.sogno.scendi(q[0], q[1], p[3], p[4], p[5])
			var tt := 0.0
			var n := 0
			for x in [1.2, 3.4, 5.5, 7.4, 9.0, 11.6, 12.3]:
				while tt < x:
					await get_tree().process_frame
					tt += get_process_delta_time()
				snap("%s/z%d.png" % [p[1], n])
				n += 1
			await wait(1.5)
			print("sogno visibile ", G.main.sogno.visible, " mappa ", G.map)
			get_tree().quit()
			return
		"fasc":
			await fasc(p)
			return
		"opzioni":   # opzioni[:cartella]  opzioni, tasti, luminosità, finestra, salvataggio di riserva, nemici, boss (con cartella: schermate)
			await opzioni(p)
		"film":
			await film(p)
			return
		"dshot":
			await dshot(p)
			return
	if G.en():   # in inglese: le frasi dette nei dialoghi che sono rimaste uguali all'italiano
		var nt: Array = G.main.dlg.non_tradotte.keys()
		for k in nt: print("non tradotta: ", k)
		print("lingua %s: %d frasi uguali all'italiano" % [G.cfg.lingua, nt.size()])
	print("FINE ", p[0], " errori=", err)
	get_tree().quit(1 if err else 0)

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func snap(fn: String) -> void:
	get_viewport().get_texture().get_image().save_png(fn.replace("|", ":"))

func check() -> void:
	var D = G.main.dlg
	var W = G.main.world
	var maps: Dictionary = W.read_maps()
	var EN: Dictionary = load("res://data/enemies.gd").DATA
	var used = {}
	print("mappe: ", maps.size(), "  etichette: ", D.labels.size(), "  nemici: ", EN.size())
	for k in EN:
		var e: Dictionary = EN[k]
		if e.has("char"):
			if not ResourceLoader.exists("res://assets/chars/%s.png" % e.char): bad("sprite " + k)
		elif not ResourceLoader.exists("res://assets/enemies/%s.png" % e.get("spr", k)): bad("sprite " + k)
		for m in e.moods: if not e.acts.has(m[1]): bad("%s: azione %s" % [k, m[1]])
		for f in ["n", "hp", "atk", "check", "wake", "kill", "intro"]: if not e.has(f): bad("%s manca %s" % [k, f])
	var enemies_n = 0
	for mid in maps:
		var m: Dictionary = maps[mid]
		var H: Dictionary = m.H
		if W.rows_id.find(H.get("tiles", "")) < 0: bad(mid + ": tessere " + H.get("tiles", "?"))
		if H.has("music") and H.music != "silenzio" and not ResourceLoader.exists("res://assets/music/%s.wav" % H.music): bad(mid + " musica " + H.music)
		if H.has("occhi"):
			used[H.occhi] = 1
			if not D.labels.has(H.occhi): bad(mid + ": occhi=" + H.occhi + " etichetta mancante")
		if H.has("amb") and not ResourceLoader.exists("res://assets/amb/%s.wav" % H.amb): bad(mid + " ambiente " + H.amb)
		if H.has("ivo") and not ResourceLoader.exists("res://assets/chars/%s.png" % H.ivo): bad(mid + " ivo=" + H.ivo)
		var seen = {}
		for r in m.rows: for c in r: seen[c] = 1
		for k in m.defs:
			var d: Dictionary = m.defs[k]
			if not seen.has(k): bad("%s: segno %s mai usato" % [mid, k])
			for dk in ["dlg", "lock", "after"]:
				if d.has(dk):
					used[d[dk]] = 1
					if not D.labels.has(d[dk]): bad("%s:%s etichetta %s" % [mid, k, d[dk]])
			match d.type:
				"door":
					var t: PackedStringArray = d.to.split(":")
					if not maps.has(t[0]): bad("%s:%s porta verso %s" % [mid, k, d.to])
					elif not maps[t[0]].defs.has(t[1]): bad("%s:%s segno inesistente %s" % [mid, k, d.to])
					if d.has("need") and not d.has("lock"): bad("%s:%s need senza lock" % [mid, k])
				"enemy":
					enemies_n += 1
					if not EN.has(d.id): bad("%s nemico %s" % [mid, d.id])
				"npc": if not ResourceLoader.exists("res://assets/chars/%s.png" % d.spr): bad("%s sprite %s" % [mid, d.spr])
				"obj":
					if d.has("spr") and not ResourceLoader.exists("res://assets/props/%s.png" % d.spr): bad("%s oggetto %s" % [mid, d.spr])
					if d.has("alt"):
						for q in String(d.alt).split(","): if not ResourceLoader.exists("res://assets/props/%s.png" % q.get_slice(":", 1)): bad("%s oggetto %s" % [mid, q])
				"chest": if d.has("item") and not (G.ITEMS.has(d.item) or G.EQUIP.has(d.item)): bad("%s oggetto %s" % [mid, d.item])
				"prop": if d.id != "-" and not ResourceLoader.exists("res://assets/props/%s.png" % d.id): bad("%s oggetto %s" % [mid, d.id])
				"eco":
					if not ResourceLoader.exists("res://assets/props/%s.png" % d.get("spr", "")): bad("%s eco %s" % [mid, d.get("spr", "?")])
					if m.H.has("noblink") and m.H.noblink == "mai": bad("%s: eco dove gli occhi non si chiudono" % mid)
				"moto":
					if not ResourceLoader.exists("res://assets/props/%s.png" % d.get("spr", "")): bad("%s moto %s" % [mid, d.get("spr", "?")])
					if d.has("porta") and d.get("on", "") != "~": bad("%s: la barca %s non è sull'acqua (on=~)" % [mid, k])
				"stella": if not ResourceLoader.exists("res://assets/chars/%s.png" % d.get("spr", "bimbo")): bad("%s stella %s" % [mid, k])
				"save", "lever", "trig", "spawn": pass
				_: bad("%s tipo %s" % [mid, d.type])
		# raggiungibilità: a occhi chiusi e aperti, dal primo accesso
		G.new_game()
		G.f["cap"] = 7 if mid.begins_with("rea") else (6 if mid.begins_with("tor") else 3)
		G.f["quiete_ok"] = 1
		var start = ""
		for k in m.defs: if m.defs[k].type in ["door", "spawn"]:
			start = k
			break
		if start == "":
			for k in m.defs: start = k
		W.load_map(mid, start)
		var c0 = Vector2i((W.player.position / 16).floor())
		if W.tile_solid(c0.x, c0.y): bad("%s: arrivo da %s dentro un muro %s" % [mid, start, c0])
		var q: Array = [c0]
		var vis = {c0: 1}
		while not q.is_empty():
			var c: Vector2i = q.pop_back()
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + v
				if vis.has(n) or n.x < 0 or n.y < 0 or n.x >= W.W or n.y >= W.R: continue
				W.eyes = true
				var so: bool = W.tile_solid(n.x, n.y) and not W.binario(n.x, n.y)   # dove passa una barca si arriva
				W.eyes = false
				if so: continue
				vis[n] = 1
				q.append(n)
		for cell in W.mk:
			var k: String = W.mk[cell]
			if W.H.has("noblink") and not G.cond(W.H.noblink) and not G.cond(m.defs[k].get("if", "")): continue
			var near: bool = vis.has(cell)
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if vis.has(cell + v): near = true
			if not near: bad("%s: segno %s in %s irraggiungibile" % [mid, k, cell])
			if m.defs[k].type in ["door", "save"] and G.cond(m.defs[k].get("if", "")):
				W.load_map(mid, k)
				var cc = Vector2i((W.player.position / 16).floor())
				if W.tile_solid(cc.x, cc.y): bad("%s: arrivo a %s dentro un muro" % [mid, k])
				if W.mk.has(cc) and m.defs[W.mk[cc]].type == "door": bad("%s: arrivo a %s su una porta" % [mid, k])
	# salti nei dialoghi
	for l in D.labels:
		for s in D.labels[l]:
			var i: int = s.rfind("->")
			if i >= 0 and (s.begins_with(">") or s.begins_with("->") or s.begins_with("if")):
				var t: String = s.substr(i + 2).strip_edges()
				used[t] = 1
				if t != "_" and not D.labels.has(t): bad("%s -> %s inesistente" % [l, t])
			for c in ["call ", "battle ", "warp ", "load ", "risveglio ", "sogno ", "spot ", "give ", "shop ", "music "]:
				var body: String = s.substr(s.find("|") + 1).strip_edges() if s.begins_with("if") and s.find("|") > 0 else s
				if body.begins_with(c):
					var a: String = body.substr(c.length()).strip_edges()
					match c:
						"call ":
							used[a] = 1
							if not D.labels.has(a): bad("%s call %s" % [l, a])
						"battle ": if not EN.has(a): bad("%s battle %s" % [l, a])
						"warp ", "load ", "risveglio ", "sogno ", "spot ":
							var q: PackedStringArray = a.split(" ")[0].split(":")
							if not maps.has(q[0]) or not maps[q[0]].defs.has(q[1]): bad("%s load %s" % [l, a])
						"give ": if not (G.ITEMS.has(a) or G.EQUIP.has(a)): bad("%s give %s" % [l, a])
						"shop ": if not G.main.menu.SHOPS.has(a): bad("%s shop %s" % [l, a])
			if s.length() > 0 and s[0] != ">" and s.begins_with("set ") and s.split(" ").size() > 3: bad("%s: %s" % [l, s])
	for l in D.labels: if not used.has(l) and l not in ["prologo", "occhi_veglia", "rapporto", "rientro"]: print("  (non usata: ", l, ")")
	print("incontri sulle mappe: ", enemies_n)
	var words = 0
	var nlines = 0
	for l in D.labels:
		for s in D.labels[l]:
			if s.begins_with("- ") or s.find(":") > 0 or s.begins_with(">"):
				words += s.split(" ").size()
				nlines += 1
	print("righe di testo: ", nlines, "  parole: ", words)

func battles() -> void:
	G.main.auto = true
	Engine.max_fps = 0
	var EN: Dictionary = load("res://data/enemies.gd").DATA
	for k in EN:
		for mode in [0, 1]:
			G.new_game()
			G.maxhp = 200
			G.hp = 200
			G.lucidita = 3
			for fl in ["olmo_sveglio", "pim_amico"]: G.f[fl] = 1
			G.f["_botkill"] = mode
			var r: String = await G.main.fight(k)
			print("%s %s -> %s in %d turni" % [k, "stacca" if mode else "sveglia", r, G.main.battle.turn])
			if r == "": bad(k)
	# tutti gli schemi di tutte le fasi
	var B = G.main.battle
	for k in EN:
		B.E = EN[k]
		B.eid = k
		B._setup()
		var ps: Array = EN[k].get("pats", []).duplicate()
		for ph in EN[k].get("phases", []): ps.append_array(ph[1].pats)
		for p in ps:
			B.lv = float(EN[k].lv)
			B._begin(p)
			var mx = 0
			for i in 400:
				B._dodge(1.0 / 50.0, true)
				mx = maxi(mx, B.B.size() + B.LZ.size() + B.AO.size())
				if B.pt >= B.pdur: break
			if mx == 0 and not B.X.has("hands") and not B.X.has("beams"): bad("%s schema vuoto %s" % [k, p])
			if mx > 260: print("  denso: ", k, " ", p, " ", mx)

func story() -> void:
	G.main.auto = true
	var D = G.main.dlg
	G.main.mode = "world"
	for pass_i in 3:
		for l in D.labels:
			if l in ["fine_buio", "fine_due", "scelta", "scelta2", "conf_buio", "conf_due", "nuc_sonno", "nuc_andrea"] and pass_i > 0: continue
			if l == "mer_rientro" or l.begins_with("mer_zeno") and pass_i > 1: continue
			G.new_game()
			G.maxhp = 300
			G.hp = 300
			if pass_i > 0: for k in ["cap", "stato"]: G.f[k] = randi() % 6
			if pass_i == 2: for k in ["olmo_sveglio", "pim_amico", "gregorio_amico", "zeno_amico", "tullia_viva", "fermo_sveglio", "bruna_sveglia", "giallo", "giallo_detto", "nives_sveglia", "_be", "norden_vivo", "pegno_reso", "registro_bruciato"]: G.f[k] = 1
			G.main.mode = "world"
			G.main.world.load_map("uffici", "1")
			D.active = false
			if OS.has_environment("DREAN_V"): print(pass_i, " ", l)
			await D.run(l)
			for q in 6: await get_tree().process_frame
			G.main.menu.close()
	print("righe dette: ", D.stat.lines, " parole: ", D.stat.words)

func shot(p: PackedStringArray) -> void:
	G.new_game()
	G.f["sa_occhi"] = 1
	G.f["cap"] = int(p[3])
	if OS.has_environment("DREAN_F"):   # flag in più: DREAN_F="dom_fatto,finale=2"
		for q in OS.get_environment("DREAN_F").split(",", false): G.f[q.get_slice("=", 0)] = int(q.get_slice("=", 1)) if q.contains("=") else 1
	G.main.mode = "world"
	G.main.world.load_map(p[1], p[2])
	if p.size() > 5 and p[5] != "":
		G.main.world.force_eyes = true
	if p.size() > 6:   # spostamento in caselle: dx,dy
		G.main.world.player.position += Vector2(float(p[6].get_slice(",", 0)), float(p[6].get_slice(",", 1))) * 16.0
	await wait(0.9)
	snap(p[4])
	get_tree().quit()

func bshot(p: PackedStringArray) -> void:
	G.new_game()
	G.main.mode = "battle"
	var B = G.main.battle
	B.E = load("res://data/enemies.gd").DATA[p[1]]
	B.eid = p[1]
	B._setup()
	B.lv = float(B.E.lv)
	B.visible = true
	B.mood = [B._giro(B.E.moods[0][0], "u_prova"), B.E.moods[0][1]]
	B._say(B.mood[0])
	B.shown = 999
	B.state = "menu"
	B.luc = 40
	await wait(0.4)
	snap(p[3] + "_m.png")
	var ps: Array = B.E.get("pats", []).duplicate()
	for ph in B.E.get("phases", []): ps.append_array(ph[1].pats)
	B._begin(ps[int(p[2]) % ps.size()])
	B.bubble = B.E.get("lines", B.E.get("phases", [[0, {"lines": ["..."]}]])[0][1].get("lines", ["..."]))[0] if not B.E.has("phases") else B.E.phases[0][1].lines[0]
	B.open_amt = 1.0
	B.inv = 99.0
	B.state = "dodge"
	await wait(3.2)
	snap(p[3] + "_d.png")
	get_tree().quit()

# ------------------------------------------------------------ 12/12: le idee prese da Mother (schermate e controlli, con finestra)
func novita(dir: String) -> void:
	var W = G.main.world
	var B = G.main.battle
	G.new_game()
	G.f["sa_occhi"] = 1
	G.main.menu.close()
	G.main.mode = "world"
	# 1. la Veglia che si svuota: ufficio al cap. V, quattro scatole e meno gente
	G.f["cap"] = 5
	W.load_map("uffici", "S")
	var sc := 0
	for e in W.ents: if e.type == "obj" and e.a.get("spr", "") == "scatola": sc += 1
	print("uffici cap 5: scatole ", sc, "  gente ", G.main.world.vita.gente.size() if "vita" in W else -1)
	if sc != 4: bad("al cap. V in ufficio ci vogliono 4 scatole, ce ne sono %d" % sc)
	W.player.position = W.get_ent("X").position + Vector2(0, 22)
	await wait(0.9)
	snap(dir + "/n1_uffici_cap5.png")
	G.f["cap"] = 1
	W.load_map("uffici", "S")
	sc = 0
	for e in W.ents: if e.type == "obj" and e.a.get("spr", "") == "scatola": sc += 1
	if sc != 0: bad("al cap. I in ufficio non ci vogliono scatole")
	# 2. la notte di Dario
	G.f["cap"] = 5
	G.f["giallo_detto"] = 1
	W.load_map("dar_piano", "A")
	print("dar_piano: si gioca ", W.player.spr.texture.resource_path.get_file())
	if W.player.spr.texture.resource_path.get_file() != "dario.png": bad("nella notte di Dario non si gioca Dario")
	await wait(0.9)
	snap(dir + "/n2_dar_piano.png")
	W.load_map("dar_sotto", "1")
	W.player.position = W.get_ent("B").position + Vector2(0, 20)
	W.player.dirn = "up"
	W.player.upd()
	await wait(0.9)
	snap(dir + "/n3_dar_sotto.png")
	W.player.position = Vector2(27 * 16 + 8, 11 * 16 + 11)
	await wait(0.5)
	snap(dir + "/n4_dar_occhi.png")
	# 3. sopralluogo: uno svegliato (A), uno abbattuto (G), uno di due capitoli prima che scappa (E)
	G.f["cap"] = 3
	G.f["visita"] = 1
	G.f["k_dom_giardini_A"] = 1
	G.f["k_dom_giardini_G"] = 2
	W.load_map("dom_giardini", "A")
	var tipi := {}
	for e in W.ents: if e.id in ["A", "G", "E"]: tipi[e.id] = e.type
	print("sopralluogo dom_giardini: ", tipi)
	if tipi.get("A", "") != "quieto" or tipi.get("G", "") != "macchia" or tipi.get("E", "") != "enemy": bad("sopralluogo: tipi sbagliati " + str(tipi))
	var en = W.get_ent("E")
	var p0: Vector2 = en.position
	W.player.position = W.get_ent("A").position + Vector2(-24, 6)
	W.grace = 0.0
	await wait(1.0)
	snap(dir + "/n5_sopralluogo.png")
	W.player.position = p0 + Vector2(-40, 0)
	var d0: float = W.player.position.distance_to(en.position)
	await wait(1.0)
	var d1: float = W.player.position.distance_to(en.position)
	print("il nemico di due capitoli prima: distanza da Ivo ", int(d0), " -> ", int(d1), "  scontro ", G.main.mode)
	if d1 <= d0 or G.main.mode == "battle": bad("nel sopralluogo il nemico vecchio non scappa")
	W.load_map("dom_giardini", "A")   # senza sopralluogo chi è stato battuto non c'è
	G.f["visita"] = 0
	W.load_map("dom_giardini", "A")
	for e in W.ents: if e.id in ["A", "G"]: bad("fuori dai sopralluoghi i nemici battuti si vedono ancora")
	G.f.erase("k_dom_giardini_A")
	G.f.erase("k_dom_giardini_G")
	# 4. il Sonno con chi è stato chiamato, e il fiato di Clara
	for id in ["sonno", "clara"]:
		G.main.mode = "battle"
		B.E = load("res://data/enemies.gd").DATA[id]
		B.eid = id
		B._setup()
		B.lv = float(B.E.lv)
		B.visible = true
		if id == "sonno":
			B.chiamati = ["olmo", "bruna", "pim", "zeno", "gregorio", "tullia"]
			print("gorgo con 6 chiamati: ", B.aiuto())
			if absf(B.aiuto() - 0.5) > 0.01: bad("il gorgo con sei accanto deve tirare la metà")
		B.mood = [B._giro(B.E.moods[0][0], "u_prova"), B.E.moods[0][1]]
		B._say(B.mood[0])
		B.shown = 999
		B.state = "menu"
		var tt := 0.0
		while B.rig.respiro() < 0.85 and tt < 12.0:
			await get_tree().process_frame
			tt += get_process_delta_time()
		await wait(0.15)
		print(id, ": respiro ", snappedf(B.rig.respiro(), 0.01), " dopo ", snappedf(tt, 0.1), " s  usa_rig ", B.usa_rig)
		snap(dir + "/n6_%s_fiato.png" % id)
		var bm: Vector2 = B.spr.position - Vector2(B.rig.size()) * B.spr.scale / 2.0 + B.rig.bocca() * B.spr.scale
		var im := get_viewport().get_texture().get_image()
		im = im.get_region(Rect2i(Vector2i(bm) - Vector2i(40, 30), Vector2i(60, 40)))
		im.resize(240, 160, Image.INTERPOLATE_NEAREST)
		im.save_png((dir + "/n6_%s_bocca.png" % id).replace("|", ":"))
		# la cosa giusta detta mentre butta fuori l'aria vale di più
		B.luc = 0.0
		var giusto: String = B.mood[1]
		var l0: float = B.luc
		G.main.auto = true
		await B._act(giusto)
		G.main.auto = false
		print(id, ": Lucidità per la cosa giusta col fiato ", B.luc - l0, " (senza: ", B._luc(), ")")
		if B.luc - l0 < B._luc() + B.RESPIRO - 0.01 and B.rig.respiro() > 0.7: bad(id + ": il fiato non dà Lucidità in più")
		B.visible = false
	G.main.mode = "world"
	# 5. le foto: tre momenti, poi i titoli di coda (LA PORTA e IL BUIO)
	var M = G.main
	for q in [["cli_stanza", "S", "cli"], ["dom_casa", "O", "dom"], ["nuc_mare", "A", "nuc"]]:
		W.load_map(q[0], q[1])
		await wait(0.8)
		await M.foto(q[2])
		print("foto ", q[2], ": flag ", G.fl("foto_" + q[2]), "  file ", FileAccess.file_exists(G.foto_path(q[2])))
		if not G.fl("foto_" + q[2]): bad("foto %s non scattata" % q[2])
	G.f["finale"] = 2
	M.menu.credits("LA PORTA")
	await wait(1.2)
	print("titoli: foto ", M.menu.cfoto.size())
	if M.menu.cfoto.size() != 3: bad("nei titoli di coda (LA PORTA) ci vogliono 3 foto")
	snap(dir + "/n7_titoli_foto1.png")
	M.menu.fi = M.menu.cfoto.size() - 1
	M.menu.ft = M.menu.FOTO_DUR * 0.7
	await wait(0.2)
	snap(dir + "/n8_titoli_0418.png")
	M.menu.close()
	G.f["finale"] = 1
	M.menu.credits("IL BUIO")
	await wait(0.3)
	if M.menu.cfoto.size() != 4: bad("con IL BUIO dopo le foto ci vuole il NESSUN SEGNALE")
	M.menu.fi = M.menu.cfoto.size() - 1
	M.menu.ft = 1.5
	await wait(0.2)
	snap(dir + "/n9_titoli_buio.png")
	M.menu.close()
	for q in ["cli", "dom", "nuc"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(G.foto_path(q)))
	print("FINE novita errori=", err)

func dshot(p: PackedStringArray) -> void:
	G.new_game()
	G.f["cap"] = 1
	G.main.mode = "world"
	G.main.world.load_map(p[1], p[2])
	G.main.dlg.run(p[3])
	await wait(0.4)
	G.main.dlg.shown = 999
	for i in int(p[4]):
		G.main.dlg.advanced.emit()
		await wait(0.2)
		G.main.dlg.shown = 999
	await wait(0.3)
	snap(p[5])
	get_tree().quit()

# ------------------------------------------------------------ partita automatica
# Percorre la storia dall'inizio alla fine verificando che ogni tappa sia raggiungibile a piedi.
func path() -> void:
	G.main.auto = true
	var W = G.main.world
	G.main.mode = "world"
	for variant in 2:
		var buoni: bool = variant == 0
		G.main.picks = (["Stringerla", "quattordici marzo", "fino in fondo", "fiammifero", "Strapparlo", "Darle la mano", "Di là"] if buoni else ["Chi la manda", "È domenica", "Spegnere.", "Me lo dia", "Firmare", "Premere", "Di qua"]) + ["Mettere la mano in tasca", "tesserino", "Mia madre", "Risalire.", "4 - 1 - 7", "IVO", "dicevo io", "Vento", "Sfilarlo", "Metterlo", "Ci parlo io", "Girare."]
		G.new_game()
		G.f["_botkill"] = 0 if buoni else 1
		G.maxhp = 400
		G.hp = 400
		W.load_map("casa", "S")
		var rap := ["uffici R", "quiete D", "sala_veli W"]
		var steps: Array = ["casa L", "quiete D", "sala_veli W", "prova M", "prova C", "prova 2", "quiete D", "sala_veli W"]
		steps += ["dom_retro C", "dom_casa O", "dom_torre K", "dom_casa O"] + rap
		steps += ["mar_spiaggia W", "mar_relitto A", "mar_relitto B", "mar_relitto C", "mar_relitto G", "mar_spiaggia W", "mar_faro P", "mar_faro_in B", "mar_fondo K", "mar_faro_in B"] + rap
		steps += ["mer_porta U", "mer_retro Z", "mer_pegni U", "mer_casino Z", "mer_cassaforte K", "mer_casino Z"] + rap
		steps += ["arc_ingresso U", "arc_letto G", "arc_corsie P", "arc_corsie P", "arc_corsie Q", "arc_corsie Q", "arc_corsie R", "arc_corsie R", "LOCK arc_corsie 2", "arc_scuola M", "uffici_no", "arc_aula C", "arc_cuore K", "arc_letto G"]
		if buoni: steps += ["uffici A"]
		steps += ["uffici R", "dar_sotto F", "quiete D", "sala_veli W"]   # dopo il rapporto del cap. IV si gioca Dario fino al muro degli occhi
		steps += ["bia_corsia I", "bia_stanze B", "bia_stanze C", "bia_stanze D", "bia_lavanderia L", "LOCK bia_corsia 4", "bia_tullia T", "bia_cardine K"]
		steps += ["atrio M", "uffici L", "quiete D", "tor_vuoto F", "tor_brace C"]
		steps += ["rea_dorm N", "rea_corr N", "rea_citta B", "rea_atrio A", "rea_atrio B", "rea_attico V", "rea_nucleo A", "nuc_mare A"]
		# DREAN_SCRIVANIA4=1: al cap. IV Ivo si addormenta alla scrivania (uff_crollo -> rientro4) invece che sul lettino
		var scr4 := OS.has_environment("DREAN_SCRIVANIA4")
		if scr4:
			var i4: int = steps.rfind("mer_casino Z") + 3
			if steps[i4] == "sala_veli W": steps[i4] = "uffici R"
			else: bad("scrivania4: passo inatteso " + str(steps[i4]))
		for st in steps:
			if st == "uffici_no": continue
			var lock: bool = st.begins_with("LOCK ")
			var a: PackedStringArray = st.trim_prefix("LOCK ").split(" ")
			if not reach(a[0], a[1]):
				bad("variante %d: %s irraggiungibile (da %s, cap %d stato %d)" % [variant, st, G.map, G.fl("cap"), G.fl("stato")])
				break
			W.load_map(a[0], a[1])
			W.grace = 9999.0
			W.frozen = true
			var d: Dictionary = W.defs[a[1]]
			var lab: String = d.lock if lock else d.get("dlg", "")
			if d.type == "enemy":
				if lab != "": await G.main.dlg.run(lab)
				await G.main.fight(d.id)
				G.f["k_%s_%s" % a.duplicate() if false else "k_%s_%s" % [a[0], a[1]]] = 1
				if d.has("after"): await G.main.dlg.run(d.after)
			elif d.type == "lever":
				G.f[d.flag] = 1
				await G.main.dlg.run(lab)
			else: await G.main.dlg.run(lab)
			for q in 4: await get_tree().process_frame
			if G.main.mode == "battle": print("!! battaglia inattesa dopo ", st)
			if OS.has_environment("DREAN_V"): print(st, "  -> ", G.map, " cap ", G.fl("cap"), " crepe ", G.fl("crepe"))
			if scr4 and G.fl("cap") == 4 or scr4 and st.begins_with("arc_"):
				print("scr4 %s -> %s:%s cap %d stato %d _crollo4 %d _c4v %d _l4 %d libero %s" % [st, G.map, G.mark, G.fl("cap"), G.fl("stato"), G.fl("_crollo4"), G.fl("_c4v"), G.fl("_l4"), W.free_at(W.player.position, W.player)])
		print("variante %d: finale=%d crepe=%d svegli=%d staccati=%d sospetto=%d" % [variant, G.fl("finale"), G.fl("crepe"), G.fl("svegli"), G.fl("staccati"), G.fl("sospetto")])
		if G.fl("finale") != 2 - variant or G.fl("crepe") != 5: bad("variante %d: finale sbagliato" % variant)
		G.main.mode = "world"

func reach(tm: String, tk: String) -> bool:
	var W = G.main.world
	var keep := [G.map, G.mark]
	var c0 := Vector2i((W.player.position / 16).floor())
	var todo: Array = [[G.map, c0]]
	var seen := {}
	var ok := false
	while not todo.is_empty() and not ok:
		var s: Array = todo.pop_front()
		var key: String = "%s%s" % s
		if seen.has(key): continue
		seen[key] = 1
		if W.id != s[0]:
			var k0: String = W.read_maps()[s[0]].defs.keys()[0]
			W.load_map(s[0], k0)
		var blink: bool = G.fl("sa_occhi") and (not W.H.has("noblink") or G.cond(W.H.noblink))
		var ob := {}
		for e in W.ents:
			if e.box.size.x > 0: for i in int(e.a.get("w", "1")): ob[e.cell + Vector2i(i, 0)] = e.id
		var q: Array = [s[1]]
		var vis := {s[1]: 1}
		var doors := {}
		while not q.is_empty():
			var c: Vector2i = q.pop_back()
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + v
				if vis.has(n): continue
				if s[0] == tm and W.mk.get(n, "") == tk: ok = true
				W.eyes = blink
				var so: bool = W.tile_solid(n.x, n.y) and not W.binario(n.x, n.y)   # dove passa una barca si arriva
				W.eyes = false
				if so or ob.has(n): continue
				vis[n] = 1
				if W.mk.has(n) and W.defs[W.mk[n]].type == "door":
					doors[W.mk[n]] = 1
					continue
				q.append(n)
		for k in doors:
			var d: Dictionary = W.defs[k]
			if not G.cond(d.get("if", "")) or not G.cond(d.get("need", "")): continue
			var t: PackedStringArray = d.to.split(":")
			var cur: String = s[0]
			W.load_map(t[0], t[1])
			todo.append([t[0], Vector2i((W.player.position / 16).floor())])
			W.load_map(cur, k)
	W.load_map(keep[0], keep[1])
	return ok
# ------------------------------------------------------------ il prologo: stanza sette, spot, casa di Ivo
func inizio() -> void:
	G.main.auto = true
	var D = G.main.dlg
	var W = G.main.world
	G.main.start_new()
	for q in 8: await get_tree().process_frame
	print("mappa ", G.map, "  si gioca ", W.player.spr.texture.resource_path.get_file())
	if G.map != "cli_stanza": bad("nuova partita: si comincia in %s" % G.map)
	if W.player.spr.texture.resource_path.get_file() != "andrea.png": bad("nella stanza sette si gioca la bambina")
	await tap("menu")
	for q in 4: await get_tree().process_frame
	if G.main.menu.page != "": bad("nella stanza sette si apre la pausa")
	G.main.menu.close()
	for lab in ["cli_letto", "cli_sveglia", "cli_finestra", "cli_disegni", "cli_mare", "cli_lampada"]:
		for v in 7: await D.run(lab)
	for v in 4:
		await D.run("cli_papa")
		for q in 3: await get_tree().process_frame
		print("papà, visita ", v + 1, ": mappa ", G.map)
	for q in 8: await get_tree().process_frame
	print("dopo lo spot: mappa ", G.map, ":", G.mark, "  si gioca ", W.player.spr.texture.resource_path.get_file(), "  visibile ", W.player.visible, "  dialogo ", D.active)
	if G.map != "casa" or G.mark != "Y": bad("dopo lo spot non si è a casa di Ivo, accanto al letto")
	if G.fl("_ivo_letto") or G.fl("_ivo_girato"): bad("Ivo è rimasto disegnato nel letto")
	var dl: float = W.player.position.distance_to(W.get_ent("L").position) if W.get_ent("L") else 999.0
	print("Ivo dal letto: ", dl, " px")
	if dl > 30.0: bad("Ivo non si alza accanto al letto")
	if not W.player.visible or W.player.spr.texture.resource_path.get_file() != "ivo.png": bad("a casa non si gioca Ivo")
	if W.get_ent("V") == null: bad("a casa manca la TV (V) dove finisce lo spot")
	if not G.fl("_cli_ora") or not G.fl("_cli_buio"): bad("la stanza sette non è arrivata in fondo")

func inizio_tasti(dir: String) -> void:
	var W = G.main.world
	var D = G.main.dlg
	var M = G.main
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE))
	M.menu.open_title()
	await wait(0.8)
	M.menu.sel = 0
	await tap("ok")
	var t0 := Time.get_ticks_msec()
	while (D.active or G.map != "cli_stanza") and Time.get_ticks_msec() - t0 < 20000: await tap("ok")
	await wait(1.0)
	snap(dir + "/c0_stanza.png")
	await tap("occhi")
	await wait(1.2)
	snap(dir + "/c1_occhi.png")
	while D.active: await tap("ok")
	# alla finestra, poi da papà
	act_press("dx")
	await wait(1.6)
	act_release("dx")
	await wait(0.2)
	print("davanti a papà: ", (W.player.position / 16).floor(), " guarda ", W.player.dirn)
	var foto := {}
	var spot_foto := [1.0, 3.2, 7.0, 13.0, 18.0, 22.0, 26.5]
	var k := 0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:
		if M.spot.visible:
			if M.spot.corre:
				if k < spot_foto.size() and M.spot.t >= spot_foto[k]:
					snap(dir + "/s%d.png" % k)
					k += 1
			elif not foto.has("rimpicciolisce"):
				await wait(1.4)
				snap(dir + "/s_tv.png")
				foto["rimpicciolisce"] = 1
			await get_tree().process_frame
			continue
		if G.map == "casa":
			if not foto.has("casa") and not D.active:
				await wait(0.6)
				snap(dir + "/c9_casa.png")
				foto["casa"] = 1
				break
			if D.showing and not foto.has("casa_testo"):
				await wait(0.8)
				snap(dir + "/c8_quattro.png")
				foto["casa_testo"] = 1
		if D.showing and D.who == "papa" and not foto.has("papa"):
			await wait(0.9)
			snap(dir + "/c2_papa.png")
			foto["papa"] = 1
		if G.fl("_cli_letto") and not foto.has("letto") and not D.showing:
			await wait(1.6)
			snap(dir + "/c3_letto.png")
			foto["letto"] = 1
		if G.fl("_cli_ora") and not foto.has("ora"):
			await wait(0.4)
			snap(dir + "/c4_417.png")
			foto["ora"] = 1
		if G.fl("_cli_buio") and not foto.has("buio"):
			await wait(1.0)
			snap(dir + "/c5_buio.png")
			foto["buio"] = 1
		if D.showing or not D.active: await tap("ok")
		else: await get_tree().process_frame
	print("fine: mappa ", G.map, ":", G.mark, " schermate spot ", k, " ", foto.keys(), " dopo ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	get_tree().quit()

# ------------------------------------------------------------ prova con tasti veri
func tap(a: String, t := 0.06) -> void:
	act_press(a)
	await wait(t)
	act_release(a)
	await wait(0.08)

func play(p: PackedStringArray) -> void:
	var f: String = p[1]
	DirAccess.remove_absolute("user://drean_save_test.json")
	G.main.menu.open_title()
	await wait(0.6)
	G.main.menu.sel = 1 if G.has_save() else 0
	await tap("ok")
	var t0 := Time.get_ticks_msec()
	while G.main.dlg.active or G.main.menu.active or Time.get_ticks_msec() - t0 < 3000:
		await tap("ok")
		if Time.get_ticks_msec() - t0 > 90000: break
	print("prologo finito dopo ", (Time.get_ticks_msec() - t0) / 1000.0, " s, mappa ", G.map, " pos ", G.main.world.player.position)
	snap(f + "/p1.png")
	var a: Vector2 = G.main.world.player.position
	await tap("dx", 0.6)
	print("spostato di ", G.main.world.player.position - a)
	G.f["sa_occhi"] = 1
	G.main.world.load_map("prova", "1")
	G.main.fight("modulo")
	await wait(2.5)
	for i in 4: await tap("ok")
	snap(f + "/p2.png")
	# colpisci
	await tap("ok")
	await wait(0.2)
	snap(f + "/p3.png")
	var B = G.main.battle
	var shots := 0
	var vt := 0
	var t1 := Time.get_ticks_msec()
	var mode_parla := false
	while G.main.mode == "battle" and Time.get_ticks_msec() - t1 < 120000:
		match B.state:
			"strike":
				for r in B.rings:
					if r.q < 0 and r.t > 0 and absf(46.0 * (1.0 - r.t / 0.85) - 14.0) < 3.5:
						await tap("ok", 0.03)
						break
				await get_tree().process_frame
			"dodge":
				if shots == 0 and B.pt > 2.0:
					snap(f + "/p4.png")
					shots = 1
				if B.tut != vt:
					vt = B.tut
					await wait(0.35)
					snap(f + "/t%d.png" % vt)
				if B.tut == 3 and B.tut_sc == 0.0: await tap("occhi", 0.05)
				if B.tut == 6 and absf(B._dist() - 8.0) < 8.0: await tap("occhi", 0.05)
				if B.tut > 1:
					await get_tree().process_frame
					continue
				if int(B.pt * 10) % 17 == 0: act_press("occhi")
				else: act_release("occhi")
				act_press("sx" if sin(B.pt * 2.0) > 0 else "dx")
				act_release("dx" if sin(B.pt * 2.0) > 0 else "sx")
				await get_tree().process_frame
			"menu":
				act_release("sx")
				act_release("dx")
				act_release("occhi")
				await wait(0.1)
				if B.luc >= 100:
					while B.msel != 3: await tap("dx")
				else:
					while B.msel != 1: await tap("dx")
				await tap("ok")
			"sub":
				var k := 0
				for i in B.sub.size(): if B.sub[i][1] == B.mood[1]: k = i
				if not mode_parla:
					snap(f + "/p5.png")
					mode_parla = true
				B.sub_sel = k
				await tap("ok")
			"msg": await tap("ok")
			_: await get_tree().process_frame
	print("scontro finito in ", (Time.get_ticks_msec() - t1) / 1000.0, " s; modo ", G.main.mode, " svegli ", G.fl("svegli"), " hp ", G.hp, "/", G.maxhp)
	await wait(0.6)
	snap(f + "/p6.png")
	await tap("menu")
	await wait(0.2)
	snap(f + "/p7.png")
	print("pausa: ", G.main.menu.page)
	await tap("menu")
	await wait(0.4)
	G.main.world.load_map("prova", "C")
	G.main.menu.shop("domenica")
	await wait(0.3)
	snap(f + "/p8.png")
	await tap("occhi")
	get_tree().quit()
func act_press(a: String) -> void:
	_ev(a, true)

func act_release(a: String) -> void:
	_ev(a, false)

var _st := {}
func _ev(a: String, on: bool) -> void:
	if _st.get(a, false) == on: return
	_st[a] = on
	var k := {"ok": KEY_Z, "occhi": KEY_X, "menu": KEY_C, "sx": KEY_LEFT, "dx": KEY_RIGHT, "su": KEY_UP, "giu": KEY_DOWN}
	var e := InputEventKey.new()
	e.physical_keycode = k[a]
	e.keycode = k[a]
	e.pressed = on
	Input.parse_input_event(e)
# ------------------------------------------------------------ le regole dei boss viste a schermo (src/regole.gd)
func regole(p: PackedStringArray) -> void:
	# boss: [schema, fase]
	var prove := {"clara": [7, 2], "guardamare": [2, 0], "banco": [1, 0], "prof": [3, 1], "fermo": [1, 0], "quiete": [1, 1], "brace": [5, 2], "norden": [3, 1], "sonno": [0, 0]}
	var dirs := [Vector2.ZERO]
	for i in 8: dirs.append(Vector2.from_angle(TAU * i / 8))
	for k in prove:
		if p.size() > 2 and p[2] != k: continue
		G.new_game()
		G.maxhp = 999
		G.hp = 999
		G.main.mode = "battle"
		var B = G.main.battle
		B.E = load("res://data/enemies.gd").DATA[k]
		B.eid = k
		B._setup()
		B.lv = float(B.E.lv)
		B.visible = true
		B.turn = 1
		var ps: Array = []
		for ph in B.E.phases: ps.append_array(ph[1].pats)
		B.phase = prove[k][1]
		B.luc = 34.0 * B.phase
		B._begin(ps[prove[k][0]])
		B.pdur = 99.0
		if k == "quiete": B.reg.sonno = 0.55
		B.open_amt = 1.0
		B.state = "dodge"
		var t0 := Time.get_ticks_msec()
		var foto := 0
		while foto < 2:
			await get_tree().process_frame
			var tt := (Time.get_ticks_msec() - t0) / 1000.0
			_think(B, dirs)
			for a in ["sx", "dx", "su", "giu"]: act_release(a)
			if B.bot_dir.x > 0.4: act_press("dx")
			if B.bot_dir.x < -0.4: act_press("sx")
			if B.bot_dir.y > 0.4: act_press("giu")
			if B.bot_dir.y < -0.4: act_press("su")
			if B.bot_blink and k != "prof": act_press("occhi")
			else: act_release("occhi")
			var pronta: bool = tt > [2.2, 4.6][foto]
			if k == "prof" and foto == 0: pronta = B.reg.S.get("st", 0) == 2
			if k == "banco" and foto == 1: pronta = B.reg.esito != "" and tt > 4.6
			if pronta or tt > 12.0:
				snap("%s/r_%s_%d.png" % [p[1], k, foto])
				foto += 1
		for a in ["sx", "dx", "su", "giu", "occhi"]: act_release(a)
		print(k, " colpi presi ", 999 - G.hp, " luc ", int(B.luc), " esito rulli ", B.reg.esito)
	get_tree().quit()

# ------------------------------------------------------------ equilibrio: un bot che schiva
func balance() -> void:
	G.main.auto = true
	G.new_game()
	var B = G.main.battle
	var EN: Dictionary = load("res://data/enemies.gd").DATA
	var hpt = {0: [20, 20], 1: [20, 24], 2: [29, 33], 3: [38, 42], 4: [47, 51], 5: [56, 60], 6: [66, 70], 7: [72, 76]}
	var dft = [0, 1, 2, 2, 3, 3, 4, 4]
	var dirs := [Vector2.ZERO]
	for i in 8: dirs.append(Vector2.from_angle(TAU * i / 8))
	for k in EN:
		if EN[k].get("tipo", "") == "conta": continue   # non ha colpi
		B.E = EN[k]
		B.eid = k
		B._setup()
		B.lv = float(EN[k].lv)
		G.lucidita = int(B.lv)
		var ps: Array = EN[k].get("pats", []).duplicate()
		var fasi: Array = []   # in che fase è ogni schema (le regole dei boss cambiano con la fase)
		for x in ps: fasi.append(-1)
		var nf := 0
		for ph in EN[k].get("phases", []):
			ps.append_array(ph[1].pats)
			for x in ph[1].pats: fasi.append(nf)
			nf += 1
		var tot := 0.0
		var line := ""
		B.bot_parate = 0
		B.lux_n = 0
		for ip in ps.size():
			var pt = ps[ip]
			var h := 0.0
			for rep in 10:
				B.phase = fasi[ip]
				B._begin(pt)
				B.bot_hits = 0
				var n := 0
				while B.pt < B.pdur:
					n += 1
					if n % 11 == 1:
						_think(B, dirs)
						if randf() < 0.16: B.bot_dir = dirs.pick_random()
						if B.mode == "mirror" and randf() > 0.3: B.bot_dir = -B.bot_dir
						if randf() > 0.55: B.bot_blink = false
					_lux_bot(B)
					B._dodge(1.0 / 60.0, true)
				h += B.bot_hits / 10.0
			tot += h
			line += " %.1f" % h + ("!" if h > 2.2 else "")
		var boss: bool = EN[k].has("phases")
		var turns: float = 100.0 / B._luc() / (0.72 if boss else 0.8)
		var dm: int = maxi(1, int(EN[k].atk) - dft[int(B.lv)])
		var mhp: int = hpt[int(B.lv)][1 if boss else 0]
		print("%-11s lv%d colpi %.2f  turni %.0f  danno %d su %d  => perde %d%% |%s   lucidi battuti %.1f su %.1f a turno" % [k, B.lv, tot / ps.size(), turns, dm, mhp, 100.0 * tot / ps.size() * turns * dm / mhp, line, B.bot_parate / (10.0 * ps.size()), B.lux_n / (10.0 * ps.size())])

func _think(B, dirs: Array) -> void:
	var best := -1e9
	var bd := Vector2.ZERO
	for d in dirs:
		var sc := 0.0
		for st in [0.08, 0.2, 0.36]:
			for i in B.pup.size():
				var vx: Vector2 = d * 112.0
				if B.mode == "heavy": vx = vx * 0.85 + Vector2(0, 46)
				if i == 1: vx.x = -vx.x
				var c: Vector2 = B.centers[i]
				var q: Vector2 = B.pup[i] + vx * st
				q.x = clampf(q.x, c.x - B.hw * 0.9, c.x + B.hw * 0.9)
				var m: float = maxf(0, B.lid_h(q.x, c) - 4)
				q.y = clampf(q.y, c.y - m, c.y + m)
				for b in B.B:
					if b.has("buono"): continue
					var bp: Vector2 = b.p + (b.v * st if not b.has("orb") else Vector2.ZERO)
					var w: float = 16.0 if b.k == "w" else b.r
					var ds: float = q.distance_to(bp) - w - 4
					if ds < 16: sc -= (16 - ds) * (3.0 if ds < 2 else 1.0)
				for l in B.LZ:
					var ds: float = absf((q - l.p).dot(Vector2(-l.d.y, l.d.x))) - l.w * 0.5 - 4
					if ds < 6: sc -= 40
				for a in B.AO:
					if a.has("rect"):
						if a.rect.grow(4).has_point(q): sc -= 40
					elif q.distance_to(a.p) < a.r + 6: sc -= 40
				if B.X.has("hands"):
					for h in B.X.hands:
						var e: Vector2 = B.centers[0] + Vector2.from_angle(h[0] + h[1] * st) * h[2]
						if Geometry2D.get_closest_point_to_segment(q, B.centers[0], e).distance_to(q) < 12: sc -= 60
				if B.X.has("beams"):
					for bm in B.X.beams: if absf(angle_difference((q - bm[1]).angle(), bm[0])) < bm[2] + 0.08: sc -= 60
				if B.reg.raggio() > 0.0 and q.distance_to(c) < B.reg.raggio() + 8: sc -= 60
				var ag: Dictionary = B.reg.S.get("ago", {})
				if not ag.is_empty() and q.distance_to(ag.p) < 12: sc -= 60
				sc -= q.distance_to(c) * 0.03
		if sc > best:
			best = sc
			bd = d
	B.bot_dir = bd
	B.bot_blink = best < -55 * B.pup.size()

## Ogni fotogramma: se un colpo lucido sta per toccare l'iride, chiudere gli occhi adesso (come farebbe chi ha capito).
func _lux_bot(B) -> void:
	if B.bl > 0.0 or B.bl_cd > 0.0: return
	for q in B.pup:
		for b in B.B:
			if b.get("lux", false) and b.life > 0:
				if q.distance_to(b.p) - b.r - 4.0 < 3.0: B.bot_blink = true
# ------------------------------------------------------------ filmato: etichetta giocata con tasti veri, una schermata per battuta
func film(p: PackedStringArray) -> void:
	# film:cartella:prefisso:etichetta:mappa:segno:cap:ogni:max:flag+flag
	var f: String = p[1]
	G.new_game()
	G.f["sa_occhi"] = 1
	G.f["cap"] = int(p[6])
	if p.size() > 9: for x in p[9].split("+"): if x != "": G.f[x] = 1
	if p[3] == "NUOVA":
		G.main.menu.open_title()
		await wait(0.6)
		G.main.menu.sel = 1 if G.has_save() else 0
		await tap("ok")
		await wait(1.4)
	else:
		G.main.menu.close()
		G.main.mode = "world"
		G.main.world.load_map(p[4], p[5])
		await wait(1.0)
		if p[3] == "MORTE":
			G.hp = 1
			G.main.fight("modulo")
			while G.main.battle.state != "menu":
				await tap("ok")
			G.main.battle.msel = 1
			await tap("ok")
			while G.main.battle.state != "dodge": await tap("ok")
			await wait(0.8)
			G.hp = 0
			await wait(2.5)
		else: G.main.dlg.run(p[3])
	var n := 0
	var shot := 0
	var t0 := Time.get_ticks_msec()
	while shot < int(p[8]) and Time.get_ticks_msec() - t0 < 60000:
		var D = G.main.dlg
		if D.showing or D.choosing or D.card != "":
			if D.card != "": await wait(1.2)
			D.shown = 9999
			await wait(0.12)
			if n % int(p[7]) == 0:
				snap("%s/%s%02d.png" % [f, p[2], shot])
				print(shot, " | occhio ", G.main.lid.get_shader_parameter("aperto"), " | ", D.card if D.card != "" else " ".join(D.lines))
				shot += 1
			n += 1
			if D.card != "": await wait(2.6)
			else: await tap("ok")
		elif G.main.menu.page == "credits":
			await wait(3.0)
			snap("%s/%s%02d.png" % [f, p[2], shot])
			print(shot, " | titoli di coda")
			break
		else: await get_tree().process_frame
	get_tree().quit()
func fasc(p: PackedStringArray) -> void:
	var f: String = p[1]
	G.new_game()
	G.inv = ["caffe", "torta", "sale", "gettone"]
	G.bag_eq = ["penna", "cravatta", "tagliacarte", "sciarpa"]
	G.notes = ["Turno alle nove meno tre.", "Una scalza. Sapeva della tasca.", "PACE OLMO, 71. Distretto Uno. Dice che non è domenica.", "Targa nell'atrio: · · D R E A  N · · · · ·"]
	G.hp = 13
	G.main.menu.close()
	G.main.mode = "world"
	var n := 0
	for x in [["uffici", "1", 1, 0, 25], ["dom_viale", "S", 1, 2, 45], ["uffici", "1", 6, 3, 85], ["rea_dorm", "S", 7, 1, 85], ["uffici", "1", 3, 4, 65]]:
		G.f["cap"] = x[2]
		G.f["sospetto"] = x[4]
		G.f["crepe"] = n
		G.main.world.load_map(x[0], x[1])
		G.main.menu.open_pause()
		G.main.menu.F.tab = x[3]
		G.main.menu.F.focus = 1
		G.main.menu.F.sel = 1
		await wait(0.6)
		snap("%s/f%d.png" % [f, n])
		n += 1
	G.main.menu.close()
	G.main.world.load_map("dom_viale", "S")
	G.main.menu.shop("domenica")
	await wait(0.3)
	snap(f + "/f5.png")
	G.main.menu._done()
	G.main.menu.save_prompt()
	await wait(0.3)
	snap(f + "/f6.png")
	get_tree().quit()
# ------------------------------------------------------------ ripetizioni: parla 9 volte con tutti, in ogni momento della storia
const _SCENE := ["rea_norden", "tor_brace", "bia_tullia", "pro_brace"]   # scene uniche, non si ripetono
func ripeti() -> void:
	G.main.auto = true
	var W = G.main.world
	var D = G.main.dlg
	G.main.mode = "world"
	G.main.picks = ["Aspetta un attimo", "Lasciamo perdere", "Ancora un momento", "No.", "Ci firmavo", "Velo.", "Essere o non essere", "Lasciar stare", "Aspettare"]
	var maps: Dictionary = W.read_maps()
	var persone := 0
	var muti := {}
	for mid in maps:
		for k in maps[mid].defs:
			var d: Dictionary = maps[mid].defs[k]
			var lab: String = d.get("dlg", d.get("lock", ""))
			if d.type == "door": lab = d.get("lock", "")
			if lab == "" or lab in _SCENE or d.type not in ["npc", "door", "obj"]: continue
			var parla: bool = d.type == "npc"
			var ctx: Array = []
			var z: String = mid.get_slice("_", 0)
			if z in ["casa", "strada", "atrio", "uffici", "quiete", "sala", "tetto"]:
				for c in 7:
					for s in ([0, 1, 3] if c < 6 else [0]):
						ctx.append({"cap": c, "stato": s, "_lt": 1, "_niv6": 1, "_tb%d" % c: 1})
						ctx.append({"cap": c, "stato": s, "giallo": 1, "giallo_detto": 1, "olmo_sveglio": 1, "clara_viva": 1, "bruna_sveglia": 1, "registro_bruciato": 1, "pegno": 1, "pegno_reso": 1, "gregorio_amico": 1, "vista_targa": 1, "quiete_viva": 1, "quiete_ok": 1, "_lt": 1, "_ff1": 1, "_ff2": 1, "_ff3": 1, "_tb%d" % c: 1})
				# a stato 0 la Direttrice dà l'incarico
				for c in range(2, 6):   # dopo un sopralluogo la Direttrice lo commenta
					ctx.append({"cap": c, "stato": 0, "_vq": 1, "vis_ult": c - 1, "registro_bruciato": c % 2, "dom_fatto": 1, "mar_fatto": 1, "mer_fatto": 1, "arc_fatto": 1})
			elif z in ["rea", "nuc"]:
				ctx.append({"cap": 3, "stato": 2, "sa_occhi": 1})
				for fi in [1, 2]:   # dopo i titoli di coda, nei due finali
					ctx.append({"cap": 7, "stato": 0, "finale": fi, "dopo": 1, "finito": 1, "norden_ok": 1, "guardie_ok": 1, "sonno_ok": 1, "sa_occhi": 1})
					ctx.append({"cap": 7, "stato": 0, "finale": fi, "dopo": 1, "finito": 1, "norden_ok": 1, "guardie_ok": 1, "sonno_ok": 1, "sa_occhi": 1, "tullia_viva": 1, "fermo_sveglio": 1, "olmo_sveglio": 1, "giallo_detto": 1, "zeno_amico": 1, "registro_bruciato": 1, "nives_sveglia": 1, "_be": 1, "bruna_sveglia": 1, "bada": 1, "guido_detto": 1, "norden_vivo": 1, "quiete_viva": 1, "gregorio_amico": 1, "pim_amico": 1})
				ctx.append({"cap": 3, "stato": 2, "dom_fatto": 1, "sa_olmo": 1, "olmo_scelto": 1, "mar_fatto": 1, "bruna_scelta": 1, "bruna_sveglia": 1, "pim_visto": 1, "pim_luce": 1, "pim_amico": 1, "mer_fatto": 1, "registro_bruciato": 1, "arc_fatto": 1, "gregorio_amico": 1, "giallo": 1, "giallo_detto": 1, "_be": 1, "tullia_scelta": 1, "tullia_viva": 1, "nives_sveglia": 1, "bia_elio_ok": 1, "rea_guido": 1, "sa_guido": 1, "guido_detto": 1, "ada_parlato": 1, "norden_ok": 1, "norden_vivo": 1, "_na": 1})
				ctx.append({"cap": 3, "stato": 2, "dom_fatto": 1, "olmo_scelto": 1, "pim_visto": 1, "giallo": 1, "_be": 1, "rea_guido": 1, "sa_guido": 1, "ada_parlato": 1, "norden_ok": 1, "sa_occhi": 1, "nives_sveglia": 1, "bia_elio_ok": 1})
			else:
				ctx.append({"cap": 3, "stato": 2, "sa_occhi": 1})
				ctx.append({"cap": 3, "stato": 2, "dom_fatto": 1, "sa_olmo": 1, "olmo_scelto": 1, "mar_fatto": 1, "bruna_scelta": 1, "bruna_sveglia": 1, "pim_visto": 1, "pim_luce": 1, "pim_amico": 1, "_mbr": 1, "_dbr": 1, "_db2": 1, "mer_pagato": 1, "mer_fatto": 1, "zeno_visto": 1, "zeno_casino": 1, "zeno_scelto": 1, "zeno_amico": 1, "registro_bruciato": 1, "pegno": 1, "pegno_reso": 1, "ha_invito": 1, "ha_combinazione": 1, "mg_vinto": 1, "arc_us": 1, "arc_fatto": 1, "greg_visto": 1, "gregorio_scelto": 1, "gregorio_amico": 1, "giallo": 1, "giallo_detto": 1, "_aa": 1, "bia_inf": 1, "ho_nome": 1, "let_i": 1, "let_v": 1, "let_o": 1, "_be": 1, "tullia_scelta": 1, "tullia_viva": 1, "nives_sveglia": 1, "bia_elio_ok": 1, "rea_guido": 1, "sa_guido": 1, "guido_detto": 1, "ada_parlato": 1, "norden_ok": 1, "norden_vivo": 1, "_na": 1, "k_prova_M": 1})
				ctx.append({"cap": 3, "stato": 2, "dom_fatto": 1, "sa_olmo": 1, "olmo_scelto": 1, "clara_fuga": 1, "pim_visto": 1, "bruna_parlato": 1, "mer_pagato": 1, "mer_fatto": 1, "zeno_visto": 1, "zeno_casino": 1, "zeno_scelto": 1, "pegno": 1, "ha_invito": 1, "ha_combinazione": 1, "giallo": 1, "_be": 1, "let_i": 1, "let_v": 1, "bia_inf": 1, "tullia_scelta": 1, "greg_visto": 1, "ada_parlato": 1, "rea_guido": 1, "sa_guido": 1, "norden_ok": 1, "k_prova_M": 1, "sa_occhi": 1, "nives_sveglia": 1, "bia_elio_ok": 1})
				# sopralluoghi: si torna nei Distretti già chiusi (cap 5, missione 5 non ancora data)
				for kv in 2:
					var cv: Dictionary = ctx[kv + 1].duplicate()
					cv["visita"] = 1
					cv["cap"] = 5
					cv["stato"] = 0
					cv["clara_viva"] = 1 - kv
					cv["greg_visto"] = 1
					ctx.append(cv)
			if parla: persone += 1
			var gia := {}
			for c in ctx:
				G.new_game()
				G.maxhp = 500
				G.hp = 500
				G.ore = 400
				for f in c: G.f[f] = c[f]
				if not G.cond(d.get("if", "")): continue
				var cap0 := G.fl("cap")
				var st0 := G.fl("stato")
				W.load_map(mid, maps[mid].defs.keys()[0])
				var visto := {}
				for v in 9:
					D.registro = []
					await D.run(lab)
					for q in 2: await get_tree().process_frame
					if G.map != mid or G.fl("cap") != cap0 or G.fl("stato") != st0: break
					if D.registro.is_empty() and parla: muti[lab] = 1
					for r in D.registro:
						if r[0] in ["ivo", "ivo2"] or (r[0] == "" and not parla): continue
						if visto.has(r[1]) and visto[r[1]] != v and not gia.has(r[1]):
							gia[r[1]] = 1
							bad("%s (%s): alla visita %d ripete «%s» della %d  [%s]" % [lab, mid, v + 1, r[1], visto[r[1]] + 1, "cap %d stato %d" % [cap0, st0]])
						visto[r[1]] = v
	for m in muti: bad("%s: non dice niente" % m)
	print("persone provate: ", persone)

# ------------------------------------------------------------ sopralluoghi, disegni e post-game
## Usa la sveglia davanti a Ivo come farebbe il giocatore (premendo Z accanto).
func _sveglia(scelta: String) -> void:
	var W = G.main.world
	G.main.picks = [scelta]
	for e in W.ents:
		if e.type == "save" and e.position.distance_to(W.player.position) < 24:
			W.player.dirn = W._dirname(e.position - W.player.position)
			await W._interact()
			for q in 4: await get_tree().process_frame
			return
	bad("nessuna sveglia vicino a Ivo in " + W.id)

func dopo() -> void:
	G.main.auto = true
	var W = G.main.world
	var D = G.main.dlg
	G.main.mode = "world"
	G.new_game()
	G.maxhp = 300
	G.hp = 300
	for k in ["dom_fatto", "mar_fatto", "mer_fatto", "arc_fatto", "sa_occhi", "greg_visto", "pim_visto", "pim_luce", "pim_amico", "mer_pagato", "olmo_scelto", "clara_fuga", "clara_ok", "granchio_ok", "banco_ok", "prof_fatta", "bruna_parlato", "bruna_scelta", "zeno_scelto", "zeno_casino", "ha_invito", "ha_combinazione", "gregorio_scelto", "arc_codice", "_db2", "olmo_aperto"]: G.f[k] = 1
	G.f["cap"] = 5
	var hp0 := G.maxhp
	var posti := [["Domenica.", "dom_viale", "dom_retro", 1], ["Mareferma.", "mar_molo", "mar_scogli", 2], ["Il Mercato.", "mer_porta", "mer_pegni", 3], ["L'Archivio.", "arc_ingresso", "arc_letto", 4]]
	for p in posti:
		W.load_map("sala_veli", "W")
		G.main.picks = [p[0]]
		await D.run("vel_usa")
		if G.map != p[1] or G.fl("visita") != 1: bad("sopralluogo %s: sono in %s, visita %d" % [p[0], G.map, G.fl("visita")])
		if not reach(p[2], "D"): bad("disegno irraggiungibile in " + p[2])
		W.load_map(p[2], "D")
		await D.run(W.defs["D"].dlg)
		if not G.fl("dis_%d" % p[3]): bad("disegno %d non preso" % p[3])
		W.refresh()
		for e in W.ents: if e.id == "D": bad("il disegno %d resta per terra" % p[3])
		if p[3] == 1:   # il bambino nella siepe, se si conosce Gregorio
			await D.run("dom_bimbo2")
			if not G.fl("dis_5"): bad("il bambino della siepe non dà il disegno")
		# si risale dalla sveglia più vicina al punto d'arrivo
		W.load_map(p[1], "S")
		await _sveglia("Non ancora")
		if G.map != p[1]: bad("«Non ancora» mi ha riportato su")
		await _sveglia("Caricarla")
		if G.map != "sala_veli" or G.fl("visita") or G.fl("stato") != 0: bad("risalita da %s: mappa %s visita %d stato %d" % [p[1], G.map, G.fl("visita"), G.fl("stato")])
	if G.fl("disegni") != 5 or G.maxhp != hp0 + 10: bad("disegni %d, veglia massima %d (attesa %d)" % [G.fl("disegni"), G.maxhp, hp0 + 10])
	if G.fl("sospetto") != 12: bad("sospetto dopo 4 sopralluoghi: %d" % G.fl("sospetto"))
	W.load_map("quiete", "1")
	await D.run("qui_main")
	if G.fl("_vq") or G.fl("stato") != 0: bad("la Direttrice non commenta il sopralluogo")
	await D.run("qui_main")
	if G.fl("stato") != 1: bad("dopo il commento la Direttrice non dà l'incarico")
	# nel Mercato si può risalire anche da Zeno
	G.f["stato"] = 0
	W.load_map("sala_veli", "W")
	G.main.picks = ["Il Mercato."]
	await D.run("vel_usa")
	G.main.picks = ["Risalire."]
	await D.run("mer_zeno2")
	if G.map != "sala_veli" or G.fl("stato") != 0: bad("risalendo da Zeno: mappa %s stato %d" % [G.map, G.fl("stato")])
	print("sopralluoghi: disegni=%d veglia=%d sospetto=%d" % [G.fl("disegni"), G.maxhp, G.fl("sospetto")])
	# post-game, nei due finali
	for fi in [1, 2]:
		var dis: int = G.fl("disegni")
		G.new_game()
		G.f["disegni"] = dis
		for k in ["cap", "norden_ok", "guardie_ok", "sonno_ok", "sa_nome", "nives_sveglia", "quiete_viva", "pim_amico", "gregorio_amico"]: G.f[k] = 7 if k == "cap" else 1
		W.load_map("nuc_mare", "1")
		G.main.picks = ["Di qua" if fi == 1 else "Di là", "Girare."]
		await D.run("scelta")
		for q in 4: await get_tree().process_frame
		if G.map != "rea_citta" or not G.fl("dopo") or G.fl("finale") != fi: bad("finale %d: dopo i titoli sono in %s, dopo=%d" % [fi, G.map, G.fl("dopo")])
		if G.main.mode != "world": bad("finale %d: non si torna a camminare" % fi)
		var s := G.peek_save()
		if s.get("map", "") != "rea_citta" or int(s.f.get("dopo", 0)) != 1: bad("finale %d: salvataggio automatico mancante" % fi)
		if not reach("rea_nucleo", "A"): bad("finale %d: la culla non si raggiunge" % fi)
		W.load_map("rea_nucleo", "A")
		G.main.picks = ["Metterlo"]
		await D.run("rea_culla")
		if fi == 1 and G.map != "rea_nucleo": bad("IL BUIO: dalla culla vuota si scende lo stesso")
		if fi == 2:
			if G.map != "nuc_mare": bad("LA PORTA: dalla culla non si torna da Andrea (%s)" % G.map)
			for e in W.ents: if e.type == "npc" and e.a.spr in ["olmo", "bruna", "zeno"]: bad("LA PORTA: %s è sia in città sia nel sogno" % e.a.spr)
			await D.run("nuc_andrea")
			if G.fl("finale") != 2: bad("LA PORTA: Andrea rifà la scelta")
			W.load_map("nuc_mare", "S")
			await _sveglia("Caricarla")
			if G.map != "rea_nucleo": bad("LA PORTA: dalla sveglia di Andrea non si risale (%s)" % G.map)
		W.load_map("rea_corr", "1")
		for e in W.ents: if e.type == "enemy": bad("finale %d: guardie ancora in giro dopo la fine" % fi)
		print("finale %d: dopo in %s, salvato in %s" % [fi, G.map, s.get("map", "")])

# ------------------------------------------------------------ boss con tasti veri: boss:etichetta:mappa:segno:modo
func boss(p: PackedStringArray) -> void:
	G.new_game()
	G.f["sa_occhi"] = 1
	G.maxhp = 2000
	G.hp = 2000
	G.main.menu.close()
	G.main.mode = "world"
	G.main.world.load_map(p[2], p[3])
	await wait(0.8)
	var fin := [false]
	var go := func():
		if p[1].begins_with("!"):   # boss:!nemico:...  uno scontro diretto, senza etichetta (la lezione del Modulo saltata)
			G.f["_hx"] = 1
			await G.main.fight(p[1].substr(1))
		else: await G.main.dlg.run(p[1])
		fin[0] = true
	go.call()
	var B = G.main.battle
	var D = G.main.dlg
	var t0 := Time.get_ticks_msec()
	var st := {}
	var turns := 0
	G.main.battle.bot_parate = 0
	var luc_carica := 0.0
	while not fin[0] and Time.get_ticks_msec() - t0 < 270000:
		if D.showing or D.choosing:
			D.shown = 9999
			await tap("ok", 0.03)
		elif G.main.mode == "battle":
			st[B.state] = 1
			turns = B.turn
			match B.state:
				"strike":
					for r in B.rings:
						if r.q < 0 and r.t > 0 and absf(46.0 * (1.0 - r.t / 0.85) - 14.0) < 3.5:
							await tap("ok", 0.03)
							break
					await get_tree().process_frame
				"dodge":
					if p[4] == "lucidi":   # niente scorciatoie: si aspettano i colpi lucidi e si battono col tasto vero
						var c0: int = B.cariche
						for b in B.B:
							if b.get("lux", false) and b.life > 0 and B.bl <= 0.0 and B.bl_cd <= 0.0 and B.pup[0].distance_to(b.p) - b.r - 4.0 < 4.0:
								st["lucido visto"] = 1
								act_press("occhi")
								await get_tree().process_frame
								act_release("occhi")
								break
						if B.cariche > c0: st["carica presa"] = st.get("carica presa", 0) + 1
						# l'iride va incontro al primo colpo lucido che vede
						var lx = null
						for b in B.B: if b.get("lux", false) and b.life > 0: lx = b
						for a in ["sx", "dx", "su", "giu"]: act_release(a)
						if lx != null:
							var dv: Vector2 = lx.p - B.pup[0]
							if absf(dv.x) > 6: act_press("dx" if dv.x > 0 else "sx")
							if absf(dv.y) > 6: act_press("giu" if dv.y > 0 else "su")
						await get_tree().process_frame
						continue
					if p[4] == "muori" and B.tries == 0: G.hp = 0
					if B.pt > 0.6: B.pt = maxf(B.pt, B.pdur - 0.1)
					await get_tree().process_frame
				"menu":
					var w := 0 if p[4] == "stacca" else (3 if B.luc >= 100 else 1)
					while B.msel != w: await tap("dx", 0.03)
					await tap("ok", 0.03)
				"sub":
					for i in B.sub.size(): if B.sub[i][1] == B.mood[1]: B.sub_sel = i
					await tap("ok", 0.03)
				"msg": await tap("ok", 0.03)
				_: await get_tree().process_frame
		else: await get_tree().process_frame
	print("lucidi battuti ", G.main.battle.bot_parate)
	print("boss ", p[1], " ", p[4], " finito=", fin[0], " esito=", G.fl("_r"), " turni=", turns, " stati=", st.keys(), " modo=", G.main.mode, " attivo=", D.active, " tempo=", (Time.get_ticks_msec() - t0) / 1000)
	get_tree().quit()
# ------------------------------------------------------------ mappe intere in PNG
func _cap_of(mid: String) -> int:
	return 7 if mid.begins_with("rea") or mid.begins_with("nuc") else (6 if mid.begins_with("tor") else 3)

func mappe(p: PackedStringArray) -> void:
	var W = G.main.world
	G.main.menu.close()
	for mid in W.read_maps():
		if p.size() > 2 and not mid.begins_with(p[2]): continue
		G.new_game()
		G.f["cap"] = _cap_of(mid)
		for f in ["brace_nota", "quiete_ok", "pim_visto"]: G.f[f] = 1
		var k0: String = W.read_maps()[mid].defs.keys()[0]
		W.load_map(mid, k0)
		var im: Image = Image.create(W.W * 16, W.R * 16, false, Image.FORMAT_RGBA8)
		im.fill(Color(0.02, 0.02, 0.04))
		im.blend_rect(W.img_open, Rect2i(Vector2i.ZERO, W.img_open.get_size()), Vector2i.ZERO)
		var ns: Array = W.ysort.get_children().filter(func(n): return "spr" in n and n.spr != null and n.spr.texture != null and n != W.player)
		ns.sort_custom(func(a, b): return a.position.y + a.z_index * 1000 < b.position.y + b.z_index * 1000)
		for n in ns:
			var ti: Image = n.spr.texture.get_image()
			if ti.is_compressed(): ti.decompress()
			ti.convert(Image.FORMAT_RGBA8)
			var r := Rect2i(Vector2i.ZERO, ti.get_size())
			if n.spr.region_enabled: r = Rect2i(n.spr.region_rect)
			im.blend_rect(ti, r, Vector2i((n.position + n.spr.offset - Vector2(r.size) / 2.0).floor()))
		im.save_png("%s/%s.png" % [p[1].replace("|", ":"), mid])

# ------------------------------------------------------------ errori di mappa: buchi nei muri, uscite finte, oggetti nei muri
func lint() -> void:
	var W = G.main.world
	G.main.menu.close()
	for mid in W.read_maps():
		G.new_game()
		G.f["cap"] = _cap_of(mid)
		for f in ["brace_nota", "quiete_ok"]: G.f[f] = 1
		var m: Dictionary = W.read_maps()[mid]
		W.load_map(mid, m.defs.keys()[0])
		var door := {}
		for c in W.mk: if m.defs[W.mk[c]].type == "door": door[c] = 1
		var buchi := []
		for y in W.R: for x in W.W:
			var k: int = W.k_at(x, y)
			var c := Vector2i(x, y)
			if k == 7 or k == 3 or k == 4 or door.has(c): continue
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if W.k_at(x + v.x, y + v.y) == 7: buchi.append("%d,%d" % [x, y])
			# pavimento subito sopra un muro di una sola fila senza niente sopra: va bene
		if not buchi.is_empty(): bad("%s: bordo aperto in %s" % [mid, " ".join(PackedStringArray(buchi).slice(0, 14)) + ("... (%d)" % buchi.size() if buchi.size() > 14 else "")])
		# muri di testa mancanti: pavimento con sopra un muro che ha sopra il vuoto della mappa va bene solo se e' riga 0
		# oggetti che coprono finestre, quadri o altri oggetti
		var ns: Array = W.ysort.get_children().filter(func(n): return "spr" in n and n.spr != null and n.spr.texture != null and n != W.player and n.z_index >= 0 and not (n.type == "npc" and n.a.has("wander")) and n.type != "eco")
		for i in ns.size():
			var a = ns[i]
			var sa: Vector2 = Vector2(16, 24) if a.sheet else a.spr.texture.get_size()
			var ra := Rect2(a.position + a.spr.offset - sa / 2, sa).grow(-2)
			for j in range(i + 1, ns.size()):
				var b = ns[j]
				if a.type in ["enemy", "npc"] and b.type in ["enemy", "npc"]: continue
				if a.type == "gente" or b.type == "gente" or a.type == "enemy" or b.type == "enemy": continue
				if _nm(a) == _nm(b) and _nm(a) in ["sipario", "ringhiera", "siepe", "staccionata"] or "antenna" in _nm(a) + _nm(b): continue
				if "credenza" in _nm(a) + _nm(b): continue   # le cose appoggiate sopra (su=) stanno lì apposta
				var sb: Vector2 = Vector2(16, 24) if b.sheet else b.spr.texture.get_size()
				var rb := Rect2(b.position + b.spr.offset - sb / 2, sb).grow(-2)
				var it := ra.intersection(rb)
				var mn := minf(ra.get_area(), rb.get_area())
				if it.get_area() > mn * 0.3: bad("%s: sovrapposti %s e %s in %s" % [mid, _nm(a), _nm(b), Vector2i(a.position / 16)])

func _nm(e) -> String:
	return "%s%s" % [e.spr.texture.resource_path.get_file().get_basename(), "(" + e.id + ")" if e.id != "" else ""]
# ------------------------------------------------------------ tutorial della X nel mondo, con tasti veri: ponte:cartella
func _chiudi(n := 12) -> PackedStringArray:
	var dette := PackedStringArray()
	for i in n:
		if not G.main.dlg.active: break
		if G.main.dlg.showing: dette.append(" ".join(G.main.dlg.lines))
		G.main.dlg.shown = 9999
		await tap("ok", 0.05)
		await wait(0.15)
	return dette

# (12/12) Le quattro regole nuove a occhi chiusi, provate coi tasti veri (con finestra), con due schermate ciascuna.
func chiusi(dir: String) -> void:
	dir = dir.replace("|", ":")
	var W = G.main.world
	G.main.menu.close()
	G.main.mode = "world"
	var _apri := func(mid: String, mk: String, cap: int) -> void:
		for q in 3: await _chiudi()
		G.new_game()
		G.f["sa_occhi"] = 1
		G.f["_hb"] = 1
		G.f["cap"] = cap
		G.main.mode = "world"
		W.load_map(mid, mk)
		W.grace = 9999.0   # i nemici della mappa non disturbano la prova
	# --- Mareferma: la barca va solo a occhi chiusi e porta Ivo
	await _apri.call("mar_scogli", "1", 2)
	await wait(0.3)
	W.player.position = Vector2(17 * 16 + 8, 4 * 16 + 11)
	var z = W.zattere[0]
	var z0: float = z.position.x
	act_press("dx")
	await wait(0.45)
	act_release("dx")
	await wait(0.6)
	if absf(z.position.x - z0) > 0.1: bad("mare: la barca si è mossa a occhi aperti")
	var p0: float = W.player.position.x
	snap(dir + "/chiusi_mare1.png")
	act_press("occhi")
	await wait(2.6)
	snap(dir + "/chiusi_mare2.png")
	act_release("occhi")
	var mosso: float = z.position.x - z0
	print("mare: barca %.0f px, Ivo %.0f px" % [mosso, W.player.position.x - p0])
	if mosso < 60.0: bad("mare: la barca non va a occhi chiusi")
	if absf((W.player.position.x - p0) - mosso) > 3.0: bad("mare: Ivo non è rimasto sulla barca")
	await wait(2.0)
	if W.frozen or W.player.position.x - p0 < 60.0: bad("mare: Ivo è caduto riaprendo gli occhi")
	act_press("occhi")
	await wait(1.3)
	act_release("occhi")
	await wait(0.3)
	act_press("dx")
	await wait(1.0)
	act_release("dx")
	var cx := int(W.player.position.x / 16)
	print("mare: arrivato alla colonna ", cx, " frozen=", W.frozen)
	if cx < 29: bad("mare: dall'altra parte non si arriva")
	# --- Mercato: i carretti si fermano a occhi chiusi; a occhi chiusi si attraversa senza essere presi
	await _apri.call("mer_vie", "S", 3)
	await wait(0.5)
	var c0: Array = W.carretti.map(func(c): return c.position.x)
	await wait(0.3)
	var c00: Array = W.carretti.map(func(c): return c.position.x)
	act_press("occhi")
	await wait(0.2)
	var c1: Array = W.carretti.map(func(c): return c.position.x)
	await wait(0.9)
	snap(dir + "/chiusi_mercato2.png")
	var c2: Array = W.carretti.map(func(c): return c.position.x)
	act_release("occhi")
	if c1 != c2: bad("mercato: i carretti vanno anche a occhi chiusi")
	if c0 == c00: bad("mercato: i carretti non vanno")
	await wait(1.2)
	pass   # (grace resta alta: i nemici non disturbano, i carretti hanno la loro attesa)
	var colpi := 0
	for prova in 6:   # attraversare a occhi aperti: qualcuno ci prende
		W.player.position = Vector2((8 + prova * 6) * 16 + 8, 16 * 16 + 11)
		act_press("su")
		await wait(0.75)
		act_release("su")
		print("mercato: prova %d frozen=%s dlg=%s riga %d" % [prova, W.frozen, G.main.dlg.active, int(W.player.position.y / 16)])
		if G.fl("_hc"):
			colpi += 1
			G.f["_hc"] = 0   # così si conta ogni volta (la frase esce solo la prima)
			await _chiudi()
		await wait(0.8)
	print("mercato: a occhi aperti presi %d volte su 6" % colpi)
	snap(dir + "/chiusi_mercato1.png")
	await wait(0.8)
	for q in 3: await _chiudi()
	G.f["_hc"] = 1
	var presi := 0
	for prova in 4:
		W.player.position = Vector2((10 + prova * 9) * 16 + 8, 16 * 16 + 11)
		var y0: float = W.player.position.y
		act_press("occhi")
		await wait(0.1)
		act_press("su")
		await wait(0.7)
		act_release("su")
		act_release("occhi")
		await wait(0.9)
		if W.player.position.y > y0 - 30.0: presi += 1
	print("mercato: a occhi chiusi bloccati %d volte su 4" % presi)
	if presi > 0: bad("mercato: a occhi chiusi un carretto ha preso Ivo")
	# --- Archivio: i passaggi si aprono a occhi chiusi; il bambino si muove solo a occhi chiusi e riporta alla porta
	await _apri.call("arc_scuola", "1", 4)
	await wait(0.3)
	W.player.position = Vector2(28 * 16 + 16, 11 * 16 + 11)
	act_press("su")
	await wait(0.7)
	act_release("su")
	if W.player.position.y < 10 * 16: bad("archivio: il passaggio si attraversa a occhi aperti")
	act_press("occhi")
	act_press("su")
	await wait(0.2)
	await wait(0.5)
	act_release("su")
	act_release("occhi")
	await wait(0.5)
	print("archivio: dopo il passaggio, riga ", int(W.player.position.y / 16))
	if W.player.position.y > 9 * 16: bad("archivio: il passaggio non si apre a occhi chiusi")
	var st = W.ents.filter(func(e): return e.type == "stella")[0]
	var d0: float = st.position.distance_to(W.player.position)
	await wait(1.0)
	if absf(st.position.distance_to(W.player.position) - d0) > 0.5: bad("archivio: il bambino si muove a occhi aperti")
	snap(dir + "/chiusi_scuola1.png")
	act_press("occhi")
	await wait(1.0)
	var d1: float = st.position.distance_to(W.player.position)
	snap(dir + "/chiusi_scuola2.png")
	act_release("occhi")
	print("archivio: distanza %.0f -> %.0f" % [d0, d1])
	if d0 - d1 < 35.0: bad("archivio: il bambino non viene incontro a occhi chiusi")
	await wait(1.0)
	W.player.position = st.position + Vector2(30, 0)
	act_press("occhi")
	await wait(1.5)
	act_release("occhi")
	await wait(1.2)
	print("archivio: preso=%d, Ivo alla riga %d" % [G.fl("_hs"), int(W.player.position.y / 16)])
	if not G.fl("_hs") or W.player.position.distance_to(W.ingresso) > 2.0: bad("archivio: il bambino non riporta alla porta")
	await _chiudi()
	# --- Bianco: nebbia a occhi aperti, si dirada a occhi chiusi
	await _apri.call("bia_silenzio", "1", 5)
	await wait(0.6)
	snap(dir + "/chiusi_bianco1.png")
	if W.nebbia_v < 0.9: bad("bianco: niente nebbia a occhi aperti")
	act_press("occhi")
	await wait(0.6)
	snap(dir + "/chiusi_bianco2.png")
	if W.nebbia_v > 0.1: bad("bianco: la nebbia resta a occhi chiusi")
	act_release("occhi")
	await wait(0.3)
	print("FINE chiusi errori=", err)

func ponte(p: PackedStringArray) -> void:
	var W = G.main.world
	G.new_game()
	G.f["k_prova_M"] = 1
	G.main.menu.close()
	G.main.mode = "world"
	W.load_map("prova", "C")
	W.player.position = Vector2(8 * 16 + 8, 12 * 16)
	await wait(0.3)
	act_press("giu")
	await wait(1.0)
	act_release("giu")
	print("senza permesso: dialogo=", G.main.dlg.active, " pos ", (W.player.position / 16).floor())
	G.f["sa_occhi"] = 1
	W.player.position = Vector2(8 * 16 + 8, 12 * 16)
	act_press("giu")
	await wait(1.0)
	act_release("giu")
	await wait(1.2)
	snap(p[1] + "/w1.png")
	print("cartello letto da solo: ", G.main.dlg.active, " ", await _chiudi())
	await wait(0.3)
	W.player.position = Vector2(8 * 16 + 8, 16 * 16 - 1)
	act_press("occhi")
	act_press("dx")
	await wait(0.6)
	act_release("occhi")
	act_release("dx")
	await wait(1.6)
	snap(p[1] + "/w2.png")
	print("caduta: ", await _chiudi(), " pos ", (W.player.position / 16).floor())
	W.player.position = Vector2(8 * 16 + 8, 16 * 16 - 1)
	await wait(0.4)
	act_press("occhi")
	act_press("dx")
	await wait(0.5)
	await tap("menu")
	print("pausa sul ponte (deve essere vuota): '", G.main.menu.page, "'")
	await wait(1.1)
	act_release("occhi")
	act_release("dx")
	await wait(0.3)
	snap(p[1] + "/w3.png")
	print("passato: ", (W.player.position / 16).floor())
	get_tree().quit()

# ------------------------------------------------------------ salvataggi, morte, ritorno al titolo
func salva() -> void:
	var W = G.main.world
	var M = G.main
	for mid in W.read_maps():
		for k in W.read_maps()[mid].defs:
			if W.read_maps()[mid].defs[k].type != "save": continue
			G.new_game()
			G.f["cap"] = _cap_of(mid)
			G.f["prova_salva"] = 7
			G.inv = ["torta"]
			G.notes = ["nota"]
			M.menu.close()
			M.mode = "world"
			W.load_map(mid, k)
			var pos: Vector2 = W.player.position
			G.save_game()
			G.new_game()
			if not G.load_game(): bad("%s:%s non si ricarica" % [mid, k])
			if G.fl("prova_salva") != 7 or G.map != mid or G.inv != ["torta"] or G.notes != ["nota"]: bad("%s:%s dati persi" % [mid, k])
			W.load_map(G.map, G.mark)
			if W.player.position != pos: bad("%s:%s posizione diversa" % [mid, k])
	# morte, titolo, continua: ci si deve poter muovere
	G.new_game()
	M.menu.close()
	M.mode = "world"
	W.load_map("uffici", "S")
	G.save_game()
	for modo in ["nemico", "boss"]:
		W.load_map("dom_torre", "1")
		if modo == "nemico": M.fight("palla")
		else: M.dlg.run("dom_boss")
		await _morte()
		await wait(2.5)
		if M.mode != "title": bad("%s: dopo la morte non si torna al titolo (%s)" % [modo, M.mode])
		if M.dlg.active: bad("%s: un dialogo è rimasto aperto sul titolo" % modo)
		M.menu.sel = 0
		await tap("ok")
		await wait(2.2)
		var a: Vector2 = W.player.position if W.player else Vector2.ZERO
		for x in ["giu", "sx", "dx", "su"]:
			await tap(x, 0.3)
			print("   ", x, " ", W.player.position, " busy=", M.busy(), " menu=", M.menu.active, " cool=", W.ui_cool, " dir=", G.dir())
		if W.player == null or W.player.position.distance_to(a) < 4: bad("%s: dopo Continua non ci si muove (frozen=%s modo=%s attivo=%s pagina=%s)" % [modo, W.frozen, M.mode, M.dlg.active, M.menu.page])
		print(modo, " -> ", G.map, " spostato ", W.player.position - a)
	# riprovare lo scontro
	M.fight("palla")
	await _morte(false)
	await wait(1.0)
	if M.mode != "battle" or G.hp != G.maxhp: bad("riprova: modo %s vita %d" % [M.mode, G.hp])
	# uscire dal menu di pausa non lascia comandare Ivo
	G.hp = G.maxhp

func _morte(titolo := true) -> void:
	var B = G.main.battle
	var t := 0
	while G.main.mode != "battle" or B.state != "menu":
		await tap("ok", 0.03)
		t += 1
		if t > 200: break
	while B.msel != 1: await tap("dx", 0.03)
	await tap("ok", 0.03)
	await wait(0.2)
	await tap("ok", 0.03)
	t = 0
	while B.state != "dodge":
		await tap("ok", 0.03)
		t += 1
		if t > 200: break
	await wait(0.6)
	G.hp = 0
	t = 0
	while not G.main.dlg.choosing:
		G.main.dlg.shown = 9999
		await tap("ok", 0.03)
		t += 1
		if t > 300: break
	G.main.dlg.shown = 9999
	await wait(0.2)
	if titolo: await tap("giu", 0.05)
	await tap("ok", 0.05)

# ------------------------------------------------------------ scimmia: tasti a caso su tutte le mappe, in cerca di errori e blocchi   scimmia:secondi_per_mappa[:prefisso]
func scimmia(p: PackedStringArray) -> void:
	var W = G.main.world
	var M = G.main
	var dur := float(p[1])
	var K := ["su", "giu", "sx", "dx", "su", "giu", "sx", "dx", "ok", "ok", "ok", "occhi", "menu"]
	var giri := 0
	for mid in W.read_maps():
		if p.size() > 2 and not mid.begins_with(p[2]): continue
		G.new_game()
		G.maxhp = 900
		G.hp = 900
		G.ore = 200
		G.f["sa_occhi"] = 1
		G.f["_hx"] = 1
		G.f["cap"] = _cap_of(mid)
		M.dlg.stop()
		M.menu.close()
		M.battle.visible = false
		M.mode = "world"
		W.frozen = false
		var dd: Dictionary = W.read_maps()[mid].defs
		var via: String = dd.keys()[0]
		for k in dd: if dd[k].type in ["door", "spawn", "save"]:   # partire da un segno dove si arriva davvero, non da una valigetta
			via = k
			break
		W.load_map(mid, via)
		M.lid.set_shader_parameter("aperto", 1.0)
		print("mappa ", mid)
		var t := 0.0
		var fermo := 0.0
		var inb := 0.0
		var ult := ""
		while t < dur:
			var a: String = K.pick_random()
			var d := randf_range(0.05, 0.5) if a in ["su", "giu", "sx", "dx"] else 0.05
			if M.dlg.active: d = 0.04
			act_press(a)
			await wait(d)
			act_release(a)
			await wait(0.03)
			# la pagina TASTI del fascicolo: a caso la scimmia cambierebbe i tasti e poi i suoi Z, X, C non farebbero più
			# quello che crede. La si lascia entrare (si prova anche quella pagina), ma i tasti tornano subito quelli di partenza.
			if G.attesa != "" or not G.cfg.tasti.is_empty():
				G.attesa = ""
				G.tasti_cool = 0.0
				if not G.cfg.tasti.is_empty(): G.tasti_come_prima()
			if M.dlg.showing: M.dlg.shown = 9999
			t += d + 0.03
			giri += 1
			G.hp = maxi(G.hp, 400)
			if M.mode == "battle":
				inb += d + 0.03
				if inb > 20.0: M.battle.luc = 100.0
			else: inb = 0.0
			if M.menu.page == "title" or M.mode == "title":
				M.menu.close()
				M.mode = "world"
				W.frozen = false
				break
			if M.menu.page == "pause" and M.menu.F.tab == 5 and M.menu.F.focus == 1: await tap("occhi")
			if M.menu.page == "wait": break
			var st := "%s %s %s %s %s %s %d" % [G.map, M.mode, M.dlg.active, M.battle.state, (W.player.position / 4).floor() if W.player else "-", M.dlg.stat.lines + M.menu.F.tab * 1000 + M.menu.F.sel * 100000 + M.menu.sel * 10000000, int(M.spot.t * 2) if M.spot.visible else 0]
			if st == ult: fermo += d + 0.03
			else: fermo = 0.0
			ult = st
			if fermo > 25.0:
				bad("%s: fermo da 25 s  (%s) frozen=%s pagina=%s scelta=%s mostra=%s" % [mid, st, W.frozen, M.menu.page, M.dlg.choosing, M.dlg.showing])
				break
		for k in K: act_release(k)
		# chiudere tutto quello che è in corso: scontro, dialogo, e uno scontro che sta ancora partendo (Ivo fermo, i tre
		# battiti d'occhi). Un ciclo solo: uno scontro aperto da un dialogo (Brace) partiva mentre si chiudeva il dialogo,
		# restava a metà e il suo turno sospeso rispondeva allo scontro dopo (30/11: Tasche vuote alla guardia di rea_atrio).
		var g := 0
		while g < 1300 and (M.mode == "battle" or M.dlg.active or (W.frozen and M.mode == "world")):
			if M.mode == "battle":
				M.battle.luc = 100.0
				G.hp = 900
				M.battle.msel = 3
			if M.dlg.showing: M.dlg.shown = 9999
			await tap("ok", 0.03)
			if M.menu.active and M.mode != "battle": await tap("occhi", 0.03)
			g += 1
			if g % 150 == 0: print("   ", g, " ", M.battle.eid, " ", M.battle.state, " luc ", M.battle.luc, " turno ", M.battle.turn, " done ", M.battle.done, " dlg ", M.dlg.showing, M.dlg.choosing)
		if M.mode == "battle": bad("%s: scontro che non finisce (%s)" % [mid, M.battle.state])
	print("tasti premuti: ", giri)
# ------------------------------------------------------------ level design: vicoli ciechi senza niente, uscite al buio
func vicoli() -> void:
	var W = G.main.world
	G.main.menu.close()
	for mid in W.read_maps():
		G.new_game()
		G.f["cap"] = _cap_of(mid)
		var m: Dictionary = W.read_maps()[mid]
		W.load_map(mid, m.defs.keys()[0])
		var cose := {}
		for c in W.mk: cose[c] = 1
		for e in W.ysort.get_children(): if "cell" in e: cose[Vector2i((e.position / 16).floor())] = 1
		var ok := func(x: int, y: int) -> bool: return W.k_at(x, y) in [0, 1, 2, 5, 6] and not W.block[y * W.W + x] if x >= 0 and y >= 0 and x < W.W and y < W.R else false
		var lista := []
		for y in W.R: for x in W.W:
			if not ok.call(x, y): continue
			var n := 0
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if ok.call(x + v.x, y + v.y): n += 1
			if n != 1: continue
			# quanto è lungo il vicolo
			var lung := 0
			var c := Vector2i(x, y)
			var prima := Vector2i(-9, -9)
			while lung < 30:
				var avanti := []
				for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if ok.call(c.x + v.x, c.y + v.y) and c + v != prima: avanti.append(c + v)
				if avanti.size() != 1: break
				prima = c
				c = avanti[0]
				lung += 1
			if lung < 2: continue
			var vicino := false
			for yy in range(-2, 3): for xx in range(-2, 3): if cose.has(Vector2i(x + xx, y + yy)): vicino = true
			if not vicino: lista.append("%d,%d (lungo %d)" % [x, y, lung])
		var porte := 0
		for c in W.mk: if m.defs[W.mk[c]].type == "door": porte += 1
		var buio := float(W.H.get("dark", "0"))
		if not lista.is_empty() or buio >= 0.45: print(mid, "  buio ", buio, "  porte ", porte, "  vicoli vuoti: ", ", ".join(PackedStringArray(lista)))
# ------------------------------------------------------------ opzioni, tasti, luminosità, finestra (01/12)
func _ha_tasto(a: String, pk: int) -> bool:
	for e in InputMap.action_get_events(a):
		if e is InputEventKey and e.physical_keycode == pk: return true
	return false

func _premi_fisico(pk: int) -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = pk
		e.keycode = pk
		e.pressed = on
		Input.parse_input_event(e)
		await wait(0.06)

func opzioni(p: PackedStringArray) -> void:
	var d: String = p[1] if p.size() > 1 else ""
	var M = G.main.menu
	var W = G.main.world
	if DisplayServer.get_name() != "headless":
		print("finestra ", DisplayServer.window_get_size(), " schermo utile ", DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()), " stretch ", get_tree().root.content_scale_stretch)
	# opzioni del titolo
	M.open_title()
	await wait(0.4)
	M.page = "opt"
	M.msg = "title"
	M.sel = 0
	await wait(0.2)
	if d != "": snap(d + "/o1_opzioni.png")
	G.cfg.luce = 0.5
	M.sel = 2
	for i in 3: await tap("dx")
	if absf(float(G.cfg.luce) - 0.8) > 0.01: bad("luminosità dalle opzioni: %s" % G.cfg.luce)
	M.sel = 4
	var prima: bool = G.cfg.netti
	await tap("ok")
	if G.cfg.netti == prima: bad("pixel netti non cambia")
	await tap("ok")
	M.sel = M.OPT.size() - 2
	await tap("ok")
	if M.page != "tasti": bad("la voce Tasti non apre la pagina (%s)" % M.page)
	if d != "": snap(d + "/o2_tasti.png")
	# «parlare, prendere» su K
	M.sel2 = G.RIMAPPA.find("ok")
	await tap("ok")
	if G.attesa != "ok": bad("Z non mette in attesa del tasto (%s)" % G.attesa)
	if d != "": snap(d + "/o3_attesa.png")
	await _premi_fisico(KEY_K)
	await wait(0.4)
	if G.primo("ok") != KEY_K or not _ha_tasto("ok", KEY_K): bad("ok non è passato a K")
	if not _ha_tasto("ok", KEY_ENTER): bad("ok ha perso Invio")
	if M.page != "tasti": bad("il tasto nuovo ha fatto anche altro: pagina %s" % M.page)
	# «occhi» su Z: Z non deve più valere per ok
	G.rimappa("occhi", KEY_Z)
	if _ha_tasto("ok", KEY_Z) or not _ha_tasto("occhi", KEY_Z): bad("Z doppio dopo averlo dato agli occhi")
	# «fascicolo» su K, che era di ok: si scambiano
	G.rimappa("menu", KEY_K)
	if G.primo("ok") != KEY_C or G.primo("menu") != KEY_K: bad("scambio: ok %d menu %d" % [G.primo("ok"), G.primo("menu")])
	if G.rimappa("su", KEY_F11): bad("F11 si può prendere")
	if G.con_tasti("tenere {occhi}") != "tenere Z": bad("{occhi} nei dialoghi: " + G.con_tasti("tenere {occhi}"))
	await wait(0.3)
	if d != "": snap(d + "/o4_cambiati.png")
	print("tasti: ok=%s occhi=%s menu=%s" % [G.tasto("ok"), G.tasto("occhi"), G.tasto("menu")])
	G.tasti_come_prima()
	if G.primo("ok") != KEY_Z or not _ha_tasto("ok", KEY_Z) or not _ha_tasto("occhi", KEY_X) or not _ha_tasto("menu", KEY_ESCAPE): bad("come prima")
	await wait(0.3)
	await tap("occhi")
	if M.page != "opt": bad("dai tasti non si torna alle opzioni (%s)" % M.page)
	await tap("occhi")
	if M.page != "title": bad("dalle opzioni non si torna al titolo (%s)" % M.page)
	# il fascicolo: TASTI e OPZIONI
	G.new_game()
	M.close()
	G.main.mode = "world"
	W.load_map("strada", "1")
	await wait(0.5)
	M.open_pause()
	M.F.tab = 3
	M.F.focus = 1
	M.F.sel = 4
	await wait(0.5)
	if d != "": snap(d + "/o5_fasc_tasti.png")
	await tap("ok")
	if G.attesa != "ok": bad("fascicolo: Z non mette in attesa")
	await _premi_fisico(KEY_J)
	await wait(0.4)
	if G.primo("ok") != KEY_J: bad("fascicolo: ok non è passato a J")
	if M.page != "pause": bad("fascicolo chiuso dal tasto nuovo")
	G.tasti_come_prima()
	M.F.tab = 4
	M.F.sel = 2
	await wait(0.3)
	if d != "": snap(d + "/o6_fasc_opzioni.png")
	M.close()
	# luminosità su una mappa buia
	G.f["cap"] = 4
	W.load_map("arc_corsie", "1")
	await wait(0.6)
	for l in [0.0, 0.5, 1.0]:
		G.cfg.luce = l
		await wait(0.2)
		if d != "": snap(d + "/o7_luce_%d.png" % int(l * 10))
	G.cfg.luce = 0.5
	# nemici: inseguono più svelti nei capitoli avanti
	for q in [["dom_viale", 3], ["arc_corsie", 4]]:
		W.load_map(q[0], "3" if q[0] == "dom_viale" else "1")
		await wait(0.2)
		var e = null
		for x in W.ents: if x.type == "enemy": e = x
		if e == null:
			bad("nessun nemico in " + q[0])
			continue
		var lv: int = int(W.EN[e.a.id].lv)
		W.grace = 0.0
		W.eyes = false
		W.player.position = e.position + Vector2(60, 0)
		var p0: Vector2 = e.position
		var v := 0.0
		for i in 5:
			var a: Vector2 = e.position
			W._enemy(e, 0.05)
			v = maxf(v, a.distance_to(e.position) / 0.05)
		print("nemico %s lv%d insegue a %.0f (atteso %.0f)" % [e.a.id, lv, v, 50.0 + 7.0 * lv])
		if absf(v - (50.0 + 7.0 * lv)) > 3.0 and p0 != e.position: bad("velocità nemico " + e.a.id)
	# boss: il colpo pesa di più a chi ha staccato poco
	var B = G.main.battle
	G.new_game()
	for k in ["norden", "clara", "nonna"]:
		B.E = load("res://data/enemies.gd").DATA[k]
		B.lv = float(B.E.lv)
		print("%s: Attacco %d, peso del colpo %.2f, Lucidità per la cosa giusta %d" % [k, G.atk(), B._peso_boss(), B._luc()])
	B.E = load("res://data/enemies.gd").DATA["norden"]
	B.lv = 7.0
	if absf(B._peso_boss() - 1.75) > 0.01: bad("peso boss norden")
	G.grado = 7
	G.eq.mano = "chiave"
	if B._peso_boss() != 1.0: bad("peso boss con Attacco alto: %.2f" % B._peso_boss())
	# salvataggio: se resta solo la copia .tmp, si legge quella
	G.new_game()
	G.map = "strada"
	G.mark = "1"
	G.save_game()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(G.SAVE), ProjectSettings.globalize_path(G.SAVE + ".tmp"))
	if FileAccess.file_exists(G.SAVE) or not G.has_save(): bad("salvataggio di riserva non letto")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE + ".tmp"))
	G.cfg.tasti = {}
	G.cfg.luce = 0.5
	G.cfg.netti = true
	G.save_cfg()
