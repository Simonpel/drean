extends RefCounted
## Le regole dei boss (30/11). Ogni boss aggiunge alla schivata una cosa sua, senza cambiare il resto
## (si muove l'iride, X chiude gli occhi, i colpi lucidi restano). Si sceglie con gim= in data/enemies.gd.
##  piatti  Clara: tra i colpi cadono piatti caldi; presi a occhi aperti danno Lucidità e un sorso di Veglia.
##          Dalla terza fase alcuni sono bruciati: quelli fanno male.
##  faro    Guardamare: il fascio della lanterna insegue l'iride (più piano di lei); se la vede abbastanza a lungo, spara. A occhi chiusi
##          non la vede (come i nemici sulle mappe). Dalla terza fase, se la trova, fa cadere dei puntini da prendere.
##  rulli   Il Banco: tre rulli girano sul mobile; ogni battito di ciglia ferma il prossimo. Quelli che non si fermano
##          li ferma lui, e bara. Tre uguali: pioggia di monete. Tre diversi: il Banco perde (Lucidità, colpi spariti).
##  appello Professoressa: ogni tanto fa l'appello (lampo sugli occhiali). Se chiama «Lenti?» e in quel momento si chiudono
##          gli occhi, tira i gessi. Dalla terza fase chiama anche altri nomi: con quelli si può.
##  ombra   Fermo: un'iride viola rifà la strada dell'iride con un po' di ritardo e lascia segni che fanno male.
##          Nell'ultima fase non ne lascia più.
##  caffe   Quiete: la sonnolenza sale col tempo e a ogni battito di ciglia; rallenta l'iride, allunga l'attesa delle
##          palpebre, spegne i colpi lontani. Le tazze di caffè, prese a occhi aperti, la mandano via.
##  rimando Brace: i colpi di fuoco presi a occhi appena chiusi tornano indietro e la colpiscono (Lucidità).
##          Dalla terza fase l'iride trema.
##  cucito  Norden: un ago attraversa l'occhio e lascia un filo che a occhi aperti non si passa (a occhi chiusi sì).
##          La punta dell'ago fa male.
##  gorgo   Il Sonno: la pupilla al centro tira l'iride verso di sé, di più a occhi chiusi; toccarla a occhi aperti fa male.
##          Nell'ultima fase si chiude. Le sue palpebre si aprono man mano che si sveglia.

var B
var gim := ""
var S := {}            # stato del turno (azzerato a ogni schema)
var bub_t := 0.0       # da quanto c'è la nuvoletta di adesso
var _bolla := ""
var _stato := ""
var fx := 0.0          # lampo attorno all'iride la prima volta che la regola c'è
var visto := false
var sonno := 0.0       # Quiete: resta da un turno all'altro
var rulli := [0, 1, 2] # Banco: cosa mostrano i rulli (anche fuori dalla schivata)
var esito := ""

func _init(b) -> void:
	B = b

func setup() -> void:
	gim = B.E.get("gim", "")
	S = {}
	fx = 0.0
	visto = false
	sonno = 0.0
	bub_t = 0.0
	_bolla = ""
	_stato = ""
	rulli = [0, 1, 2]
	esito = ""

func fase() -> int:
	return maxi(0, B.phase)

func tick(dt: float) -> void:
	bub_t += dt
	fx = maxf(0.0, fx - dt)
	if B.bubble != _bolla:
		_bolla = B.bubble
		bub_t = 0.0
	if B.state == "dodge" and _stato != "dodge":
		B.rig.colpo = 0.4
		if B.turn == 1 and B.tut == 0 and B.E.has("uno"): B.bubble = B.E.uno
		if gim != "" and not visto:
			visto = true
			fx = 0.9
			Snd.sfx("avviso", 1.3, 0.5)
	_stato = B.state

# ------------------------------------------------------------ inizio di ogni schema
func begin() -> void:
	S = {"t": 0.8}
	match gim:
		"faro":
			S.vista = 0.0
			S.sd = randf() * TAU
		"rulli":
			S.r = [false, false, false]
			S.off = [randf() * 4.0, randf() * 4.0, randf() * 4.0]
			S.prox = 0
			S.pioggia = 0.0
			S.mt = 0.0
			esito = ""
		"appello":
			S.t = randf_range(1.4, 2.4)
			S.st = 0
		"ombra":
			S.scia = []
			S.m = 0.4
		"cucito":
			S.fili = []
			S.ago = {}
			S.t = 0.7

# ------------------------------------------------------------ movimento (dopo quello normale)
func move(dt: float, old: Array, bot: bool) -> void:
	if gim == "": return
	match gim:
		"caffe":
			var k := 1.0 - 0.45 * sonno
			for i in B.pup.size(): B.pup[i] = old[i] + (B.pup[i] - old[i]) * k
		"rimando":
			if fase() >= 2:
				for i in B.pup.size(): B.pup[i] += Vector2.from_angle(randf() * TAU) * 52.0 * dt
		"gorgo":
			var f: float = [5.0, 7.5, 10.0, 0.0][mini(fase(), 3)] * (1.5 if B.bl > 0 else 1.0) * B.aiuto()   # con chi è stato chiamato accanto tira meno
			for i in B.pup.size():
				var d: Vector2 = B.centers[i] - B.pup[i]
				if d.length() > 2.0: B.pup[i] += d.normalized() * minf(f * dt, d.length())
		"cucito":
			if B.bl <= 0:
				for i in B.pup.size(): B.pup[i] = _blocca(old[i], B.pup[i])
	for i in B.pup.size():
		var c: Vector2 = B.centers[i]
		B.pup[i].x = clampf(B.pup[i].x, c.x - B.hw * 0.9, c.x + B.hw * 0.9)
		var m := maxf(0.0, B.lid_h(B.pup[i].x, c) - B.PR)
		B.pup[i].y = clampf(B.pup[i].y, c.y - m, c.y + m)

## Norden: a occhi aperti un filo non si passa. Ci si scivola lungo.
func _blocca(a: Vector2, b: Vector2) -> Vector2:
	var fs := _fili()
	if not _taglia(a, b, fs): return b
	var bx := Vector2(b.x, a.y)
	if not _taglia(a, bx, fs): return bx
	var by := Vector2(a.x, b.y)
	if not _taglia(a, by, fs): return by
	return a

func _fili() -> Array:
	var r: Array = []
	for fl in S.get("fili", []): r.append([fl.a, fl.b])
	var ag: Dictionary = S.get("ago", {})
	if not ag.is_empty() and ag.warn <= 0.0: r.append([ag.a, ag.p])
	return r

func _taglia(a: Vector2, b: Vector2, fs: Array) -> bool:
	for s in fs:
		var p1: Vector2 = s[0]
		var p2: Vector2 = s[1]
		if p1.distance_squared_to(p2) < 1.0: continue
		var n := (p2 - p1).orthogonal().normalized()
		var sa := (a - p1).dot(n)
		var sb := (b - p1).dot(n)
		if absf(sa) < 1.0: continue   # già sopra il filo: libero
		if absf(sb) >= 1.0 and signf(sa) == signf(sb): continue
		var u := (b - p1).dot(p2 - p1) / p1.distance_squared_to(p2)
		if u >= -0.02 and u <= 1.02: return true
	return false

# ------------------------------------------------------------ ogni fotogramma della schivata
func upd(dt: float, bot: bool) -> void:
	if gim == "" or S.is_empty(): return
	var c0: Vector2 = B.centers[0]
	var cima: float = c0.y - B.hh - 18.0
	var fine: bool = B.pt > B.pdur - 1.2
	match gim:
		"piatti":
			S.t -= dt
			if S.t <= 0.0 and not fine and _conta("piatto") < 3:
				S.t = 1.9 - 0.2 * fase()
				var b: Dictionary = B.sp(Vector2(B.rx(), cima), Vector2(randf_range(-8, 8), 34.0 + 6.0 * fase()), 5.0, "P", {"g": "piatto", "life": 9.0, "sin": [14.0, 3.0]})
				if fase() >= 2 and randf() < 0.4: b.bru = true
				else: b.buono = true
			for b in B.B:
				if b.get("g", "") == "piatto" and b.get("buono", false) and b.life > 0 and B.bl <= 0 and _vicino(b, 2.0):
					b.life = 0.0
					B._gain(2.0)
					G.heal(1)
					Snd.sfx("cura", 1.5, 0.5)
					_scintille(b.p, Color("ffb86a"), 8)
					if not S.has("detto"):
						S.detto = true
						B.bubble = B._giro(["Com'è?", "C'è anche il sugo.", "Ancora un po'?", "Piano, che scotta."], "piatto")
		"faro":
			# cerca l'iride, più piano di quanto lei si muova; a occhi chiusi non la vede e gira a vuoto
			var mira: float = (B.pup[0] - lanterna()).angle() if B.bl <= 0 else PI / 2 + sin(B.pt * 0.9 + S.sd) * 0.6
			S.a = rotate_toward(S.get("a", PI / 2), mira, (0.26 + 0.05 * fase()) * dt)
			var luci: Array = [[lanterna(), S.a, 0.1]]
			var visto_ora := false
			if B.bl <= 0:
				for l in luci:
					for q in B.pup:
						if absf(angle_difference((q - l[0]).angle(), l[1])) < l[2]: visto_ora = true
			if visto_ora: S.vista = minf(1.0, S.vista + dt / 0.75)
			else: S.vista = maxf(0.0, S.vista - dt * 0.8)
			if S.vista >= 1.0 and not fine:
				S.vista = 0.0
				var q: Vector2 = B.pup[0]
				if fase() >= 2:   # guarda in su: i puntini del soffitto
					B.bubble = B._giro(["COSA SONO?", "QUANTE SONO?", "SONO TUE?"], "faro_su")
					for i in 3: B.sp(Vector2(clampf(q.x + (i - 1) * 34, c0.x - B.hw * 0.8, c0.x + B.hw * 0.8), cima + 4), Vector2(0, 26), 4.0, "pt", {"g": "punto", "buono": true, "life": 6.0})
					Snd.sfx("nota", 1.2, 0.5)
				else:
					B.bubble = B._giro(["TROVATO.", "FERMO LÌ.", "IDENTIFICATO."], "faro")
					for l in luci:   # la luce che l'ha visto diventa un raggio
						if absf(angle_difference((q - l[0]).angle(), l[1])) < l[2] + 0.05: B.laser(q, q - l[0], 0.4, 11.0, 0.45)
					for i in 3:
						var o := Vector2(q.x + (i - 1) * 30, cima + 2)
						B.sp(o, Vector2.ZERO, 3.5, "o", {"g": "faro", "wait": 0.3, "aim": 140.0 * B.SPD[int(B.lv)], "life": 4.0})
					Snd.sfx("laser", 1.3, 0.5)
			for b in B.B:
				if b.get("g", "") == "punto" and b.life > 0 and B.bl <= 0 and _vicino(b, 2.0):
					b.life = 0.0
					B._gain(2.0)
					Snd.sfx("nota", 1.4, 0.6)
					_scintille(b.p, Color("fff2b0"), 8)
		"rulli":
			var vel := 9.0 + 2.0 * fase()
			for i in 3: if not S.r[i]: rulli[i] = int(B.pt * vel + S.off[i]) % 4
			var auto: float = [2.0, 3.0, 4.0][mini(S.prox, 2)] - 0.2 * fase()
			if S.prox < 3 and B.pt >= auto: _ferma(true)
			if S.prox >= 3 and esito == "": _esito()
			if S.pioggia > 0.0:
				S.pioggia -= dt
				S.mt -= dt
				if S.mt <= 0.0:
					S.mt = 0.075
					B.sp(Vector2(B.rx(), cima), Vector2(randf_range(-20, 20), 112.0 * B.SPD[int(B.lv)]), 4.0, "c", {"g": "moneta"})
		"appello":
			match int(S.st):
				0:
					S.t -= dt
					if S.t <= 0.0 and B.pt < B.pdur - 1.8:
						S.st = 1
						S.w = 0.6
						S.nome = "Lenti?" if fase() < 2 or randf() < 0.4 else ["Arena?", "Corsi?", "Vella?"].pick_random()
						B.bubble = S.nome
						Snd.sfx("avviso", 1.1, 0.5)
				1:
					S.w -= dt
					if S.w <= 0.0:
						S.st = 2
						S.w = 0.95
						S.preso = false
				2:
					S.w -= dt
					if S.w <= 0.0:
						S.st = 0
						S.t = randf_range(2.4, 3.6) - 0.3 * fase()
						if S.nome == "Lenti?" and not S.preso: B._gain(1.0)
		"ombra":
			S.scia.append([B.pt, B.pup[0]])
			var d: float = [1.2, 1.0, 0.8, 0.45][mini(fase(), 3)]
			while S.scia.size() > 1 and S.scia[1][0] <= B.pt - d: S.scia.pop_front()
			if B.pt >= d: S.g = S.scia[0][1]
			if S.has("g") and fase() < 3 and B.pt < B.pdur - 0.8:
				S.m -= dt
				if S.m <= 0.0:
					S.m = 0.42 - 0.04 * fase()
					var c := true
					for b in B.B: if b.get("g", "") == "segno" and b.p.distance_to(S.g) < 5.0: c = false
					if c: B.sp(S.g, Vector2.ZERO, 4.0, "m", {"g": "segno", "wait": 0.3, "life": 1.5})
		"caffe":
			sonno = minf(1.0, sonno + dt * (0.014 + 0.006 * fase()))
			S.t -= dt
			if S.t <= 0.0 and not fine and _conta("tazza") < 1:
				S.t = 3.0 - 0.3 * fase()
				var p := c0 + Vector2(randf_range(-0.7, 0.7) * B.hw, randf_range(-0.4, 0.4) * B.hh)
				B.sp(p, Vector2.ZERO, 5.0, "tz", {"g": "tazza", "buono": true, "life": 3.5})
			for b in B.B:
				if b.get("g", "") == "tazza" and b.life > 0 and B.bl <= 0 and _vicino(b, 2.0):
					b.life = 0.0
					sonno = maxf(0.0, sonno - 0.5)
					Snd.sfx("cura", 0.9, 0.5)
					_scintille(b.p, Color("c8a080"), 8)
					B.bubble = B._giro(["Il caffè.", "È freddo, lo so.", "Si lamenti pure.", "Lo fanno così da sempre."], "caffe")
		"rimando":
			for b in B.B:
				if b.life <= 0: continue
				if b.k == "f" and not b.has("rim") and B.bl > 0.42 - B.LUX_FIN and _vicino(b, 1.5):
					b.rim = true
					b.buono = true
					for x in ["wait", "aim", "home", "acc", "sin", "orb", "split", "bounce"]: b.erase(x)
					b.v = (Vector2(240, 100) - b.p).normalized() * 320.0
					b.life = b.t + 2.0
					Snd.sfx("carica", 1.6, 0.5)
					_scintille(b.p, Color("ffd27a"), 6)
				elif b.has("rim") and b.p.y < 134.0:
					b.life = 0.0
					B._gain(2.5)
					_scintille(b.p, Color("ff8a3c"), 10)
					B.create_tween().tween_method(func(v): B.mat.set_shader_parameter("lampo", v), 0.5, 0.0, 0.2)
					if not S.has("detto"):
						S.detto = true
						B.bubble = B._giro(["Così.", "Ancora.", "Lo vedi?", "Brava. Bravo. Dai."], "rimando")
		"cucito":
			S.t -= dt
			if S.ago.is_empty() and S.t <= 0.0 and B.pt < B.pdur - 1.6 and S.fili.size() < (1 if fase() < 2 else 2):   # due fili solo dalla terza fase (con gli anelli chiudevano la strada)
				var q: Vector2 = B.pup[0] + Vector2(randf_range(-26, 26), randf_range(-12, 12))
				var d: Vector2 = [Vector2(1, 0), Vector2(0, 1), Vector2(1, 0.45), Vector2(1, -0.45)].pick_random().normalized()
				if randf() < 0.5: d = -d
				var ab := _taglio(q, d, Rect2(c0.x - B.hw - 6, c0.y - B.hh - 6, B.hw * 2 + 12, B.hh * 2 + 12))
				S.ago = {"a": ab[0], "b": ab[1], "p": ab[0], "warn": 0.6}
			if not S.ago.is_empty():
				S.ago.warn -= dt
				if S.ago.warn <= 0.0:
					S.ago.p = S.ago.p.move_toward(S.ago.b, 210.0 * B.SPD[int(B.lv)] * dt)
					if B.bl <= 0:
						for q in B.pup: if q.distance_to(S.ago.p) < 3.0 + B.PR - 0.5: _ferito(bot)
					if S.ago.p.distance_to(S.ago.b) < 0.5:
						S.fili.append({"a": S.ago.a, "b": S.ago.b, "t": 0.0})
						S.ago = {}
						S.t = 0.9 - 0.1 * fase()
						Snd.sfx("botto", 1.6, 0.3)
			var vita := 3.0 if fase() >= 3 else 99.0
			for fl in S.fili: fl.t += dt
			S.fili = S.fili.filter(func(fl): return fl.t < vita)
		"gorgo":
			var r := raggio()
			if B.bl <= 0 and r > 0.0:
				for i in B.pup.size():
					if B.pup[i].distance_to(B.centers[i]) < r + B.PR - 1.0: _ferito(bot)

## Un battito di ciglia appena cominciato (chiamato da battle._dodge).
func chiusi() -> void:
	match gim:
		"rulli":
			if S.has("r") and S.prox < 3: _ferma(false)
		"appello":
			if S.get("st", 0) == 2 and S.nome == "Lenti?" and not S.preso:
				S.preso = true
				B.bubble = B._giro(["Dorme, Lenti?", "Lenti. Sveglio.", "In piedi.", "Ripeta quello che ho detto."], "appello")
				var q: Vector2 = B.pup[0]
				for i in 3: B.sp(Vector2(q.x + (i - 1) * 30, B.centers[0].y - B.hh - 16), Vector2.ZERO, 3.5, "gs", {"g": "gesso", "wait": 0.25, "aim": 150.0 * B.SPD[int(B.lv)], "life": 4.0})
				Snd.sfx("annulla", 0.7, 0.6)
		"caffe":
			sonno = minf(1.0, sonno + 0.11 + 0.03 * fase())
			B.bl_cd += 0.5 * sonno

func _ferma(da_solo: bool) -> void:
	var i: int = S.prox
	S.r[i] = true
	if da_solo and i > 0 and randf() < 0.45 + 0.15 * fase(): rulli[i] = rulli[i - 1]   # il Banco bara
	S.prox += 1
	Snd.sfx("muovi", 0.7 + i * 0.15, 0.6)

func _esito() -> void:
	var diversi := {}
	for x in rulli: diversi[x] = 1
	match diversi.size():
		1:
			esito = "vince"
			S.pioggia = 1.4
			B.bubble = B._giro(["Vince il Banco.", "Il Banco vince sempre.", "Paga."], "banco_v")
			Snd.sfx("botto", 0.8, 0.8)
			B.shake = 3.0
		3:
			esito = "perde"
			B._gain(5.0)
			for b in B.B:
				if not b.get("buono", false) and b.life > 0:
					b.life = 0.0
					B.fxp.append([b.p, Vector2(randf_range(-20, 20), -30), 0.5, Color("ffd060")])
			B.LZ = []
			B.AO = []
			B.bubble = B._giro(["...Come?", "Non è previsto.", "Rifacciamo.", "Così si perde?"], "banco_p")
			Snd.sfx("carica", 0.8, 0.7)
		_:
			esito = "pari"
			B.bubble = B._giro(["Ancora.", "Quasi.", "Riprovi."], "banco_x")

func _taglio(q: Vector2, d: Vector2, r: Rect2) -> Array:
	var t0 := -1e9
	var t1 := 1e9
	for ax in 2:
		var o: float = q[ax]
		var v: float = d[ax]
		var lo: float = r.position[ax]
		var hi: float = r.end[ax]
		if absf(v) < 1e-5: continue
		var a := (lo - o) / v
		var b := (hi - o) / v
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return [q + d * t0, q + d * t1]

func _conta(g: String) -> int:
	var n := 0
	for b in B.B: if b.get("g", "") == g and b.life > 0: n += 1
	return n

func _vicino(b: Dictionary, extra: float) -> bool:
	for q in B.pup: if q.distance_to(b.p) < b.r + B.PR + extra: return true
	return false

func _ferito(bot: bool) -> void:
	if B.inv > 0: return
	if bot:
		B.bot_hits += 1
		B.inv = 1.0
	else: B._hit()

func _scintille(p: Vector2, c: Color, n: int) -> void:
	for i in n: B.fxp.append([p, Vector2.from_angle(TAU * i / n) * 50.0, 0.6, c])

func lanterna() -> Vector2:
	return B.spr.position + Vector2(0, -29)

func raggio() -> float:
	return [4.0, 5.0, 6.0, 0.0][mini(fase(), 3)] if gim == "gorgo" and B.centers.size() == 1 else 0.0   # con due occhi tira e basta

# ------------------------------------------------------------ per il rig (src/rig.gd)
func frame(n: String) -> int:
	match n:
		"appello": return 2 if gim == "appello" and S.get("st", 0) >= 1 and B.state == "dodge" else -1
		"palpebre":   # il Sonno apre gli occhi man mano che si sveglia; quando li chiudi tu, li chiude un po' anche lui
			var k := clampi(3 - int(B.luc / 34.0), 0, 3)
			if B.bl > 0 and B.state == "dodge": k = mini(k + 1, 4)
			return k
	return -1

func guarda(rx: float, ry: float) -> Vector2:
	var t: Vector2 = B.pup[0] if B.state == "dodge" and not B.pup.is_empty() else B.C0
	var v: Vector2 = t - B.spr.position
	return Vector2(roundf(clampf(v.x / 120.0, -1, 1) * rx), roundf(clampf(v.y / 160.0, -1, 1) * ry))

func parla() -> bool:
	var D = G.main.dlg
	if D.showing and D.who == B.E.get("voce", B.eid): return true
	return B.bubble != "" and (B.state == "dodge" or B.state == "conta") and bub_t < 0.3 + B.bubble.length() * 0.035

## I rulli del Banco, disegnati nelle tre finestre del mobile.
func rig_draw(n: CanvasItem, cosa: String, o: Vector2) -> void:
	if cosa != "rulli": return
	for i in 3:
		var r := Rect2(Vector2(41 + i * 31, 64) + o, Vector2(28, 28))
		var gira: bool = B.state == "dodge" and S.has("r") and not S.r[i]
		if esito == "vince" and int(B.pt * 8) % 2 == 0: n.draw_rect(r.grow(-2), Color("ffe9a3"))
		elif esito == "perde": n.draw_rect(r.grow(-2), Color("d8d0c0"))
		var c := r.get_center()
		if gira:
			c.y += fmod(B.pt * (9.0 + 2.0 * fase()) + S.off[i], 1.0) * 10.0 - 5.0
			for k in 3: n.draw_line(Vector2(r.position.x + 3, r.position.y + 6 + k * 8), Vector2(r.end.x - 3, r.position.y + 6 + k * 8), Color(0.6, 0.55, 0.5, 0.5))
		simbolo(n, c.floor(), rulli[i])

func simbolo(n: CanvasItem, c: Vector2, s: int) -> void:
	var O := Color("12101c")
	match s:
		0:   # un'ora
			n.draw_circle(c, 9, O)
			n.draw_circle(c, 8, Color("fbf4da"))
			n.draw_line(c, c + Vector2(0, -6), O, 2)
			n.draw_line(c, c + Vector2(4, 1), O, 1)
			n.draw_rect(Rect2(c + Vector2(-1, -11), Vector2(3, 2)), Color("c9a14a"))
		1:   # un dente
			var p := PackedVector2Array([c + Vector2(-7, -8), c + Vector2(7, -8), c + Vector2(6, 1), c + Vector2(4, 9), c + Vector2(1, 3), c + Vector2(-1, 3), c + Vector2(-4, 9), c + Vector2(-6, 1)])
			n.draw_colored_polygon(p, Color("f5f0dc"))
			n.draw_polyline(p + PackedVector2Array([p[0]]), O, 1)
			n.draw_rect(Rect2(c + Vector2(-4, -6), Vector2(2, 2)), Color.WHITE)
		2:   # una chiave
			n.draw_circle(c + Vector2(-5, 0), 5, Color("7a5418"))
			n.draw_circle(c + Vector2(-5, 0), 4, Color("e8c86a"))
			n.draw_circle(c + Vector2(-5, 0), 1.6, Color("7a5418"))
			n.draw_rect(Rect2(c + Vector2(-1, -1), Vector2(10, 3)), Color("e8c86a"))
			n.draw_rect(Rect2(c + Vector2(5, 2), Vector2(2, 4)), Color("e8c86a"))
			n.draw_rect(Rect2(c + Vector2(8, 2), Vector2(1, 3)), Color("e8c86a"))
		3:   # un occhio
			n.draw_colored_polygon(B.almond(c, 9, 5, 12), Color("f7f4ee"))
			n.draw_polyline(B.almond(c, 9, 5, 12), O, 1)
			n.draw_circle(c, 3.5, Color("c8404f"))
			n.draw_circle(c, 1.5, O)

# ------------------------------------------------------------ disegno nell'arena
func vela(p: Vector2) -> float:
	if gim != "caffe" or sonno <= 0.02: return 1.0
	var r := lerpf(320.0, 46.0, sonno)
	var d := 1e9
	for q in B.pup: d = minf(d, q.distance_to(p))
	return clampf(1.0 - (d - r) / 40.0, 0.12, 1.0)

func iride(ic: Color) -> Color:
	return Color(B.E.get("col", "ff8a3c")) if gim != "" else ic

## Sotto i colpi e sopra l'occhio.
func draw(n: CanvasItem) -> void:
	if gim == "" or S.is_empty(): return
	var chiusi: bool = B.bl > 0
	match gim:
		"faro":
			if S.has("a"):
				var o := lanterna()
				var l := 230.0
				n.draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(S.a - 0.1) * l, o + Vector2.from_angle(S.a + 0.1) * l]), Color(1, 0.95, 0.7, 0.2))
			if S.get("vista", 0.0) > 0.0:
				n.draw_arc(B.pup[0].floor(), 10, -PI / 2, -PI / 2 + TAU * S.vista, 20, Color("ff6a5a"), 2.0)
		"ombra":
			if S.has("g"):
				var g: Vector2 = S.g.floor()
				n.draw_circle(g, 6, Color("c8bfff", 0.25 if fase() < 3 else 0.12))
				n.draw_arc(g, 6, 0, TAU, 16, Color("c8bfff", 0.7 if fase() < 3 else 0.3), 1.0)
				n.draw_circle(g, 2, Color("4a4a68", 0.7))
		"cucito":
			var col := Color("d8c8f0", 0.3 if chiusi else 1.0)
			for s in _fili(): _filo(n, s[0], s[1], col)
			var ag: Dictionary = S.ago
			if not ag.is_empty():
				if ag.warn > 0.0:
					var d: Vector2 = ag.b - ag.a
					var k := int(d.length() / 8.0)
					for i in k:
						if i % 2 == 0: n.draw_line(ag.a + d * (float(i) / k), ag.a + d * (float(i) + 0.6) / k, Color("ff6a5a", 0.35 + 0.3 * absf(sin(ag.warn * 18))), 1.0)
				else:
					var v: Vector2 = (ag.b - ag.a).normalized()
					n.draw_line(ag.p - v * 9, ag.p + v * 2, Color("e8eaf0"), 2.0)
					n.draw_circle(ag.p - v * 7, 1.2, Color("12101c"))
		"gorgo":
			var r := raggio()
			if r > 0.0:
				var tt := Time.get_ticks_msec() * 0.001
				for c in B.centers:
					for k in 3: n.draw_arc(c, r + 6 + k * 5, tt * (1.5 + k * 0.4), tt * (1.5 + k * 0.4) + 2.2, 14, Color("6a5fd0", 0.5 - k * 0.12), 1.0)
					n.draw_circle(c, r, Color("080714"))
					n.draw_arc(c, r, 0, TAU, 24, Color("8f7fff"), 1.0)
		"appello":
			if S.get("st", 0) >= 1:
				var a: float = 0.9 if S.st == 2 else 0.4 + 0.4 * absf(sin(B.pt * 20))
				var cc := Color("ff6a5a", a) if S.nome == "Lenti?" else Color("f0e8d0", a * 0.6)
				for c in B.centers: n.draw_polyline(B.almond(c, B.hw + 2, B.hh + 2) + PackedVector2Array([B.almond(c, B.hw + 2, B.hh + 2)[0]]), cc, 1.0)

func _filo(n: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	n.draw_line(a, b, col, 1.0)
	var d := b - a
	var k := int(d.length() / 6.0)
	var nn := d.orthogonal().normalized() * 2.0
	for i in k:
		var p := a + d * (float(i) / maxf(1, k))
		n.draw_line(p - nn, p + nn, Color(col, col.a * 0.7), 1.0)

## Sopra l'iride.
func hud(n: CanvasItem) -> void:
	if gim == "": return
	if fx > 0.0:
		for q in B.pup: n.draw_arc(q.floor(), 7 + (0.9 - fx) * 30.0, 0, TAU, 24, Color(B.E.get("col", "ffffff"), fx), 1.0)
	if gim == "caffe" and sonno > 0.05:
		for q in B.pup:   # la palpebra dell'iride si fa pesante
			var h := 12.0 * sonno * 0.75
			n.draw_rect(Rect2(q.floor() + Vector2(-6, -6), Vector2(12, h)), Color("cfc3e6"))
			n.draw_line(q.floor() + Vector2(-6, -6 + h), q.floor() + Vector2(6, -6 + h), Color("5a4f90"), 1.0)
		for i in int(sonno * 3.0 + 0.2):
			Txt.draw(n, Vector2(378 + i * 7, 236 - i * 4), "z", Color("b8acff", 0.5 + 0.5 * sonno))

## Colpi con un aspetto loro. true = disegnato qui.
func draw_b(n: CanvasItem, b: Dictionary, p: Vector2, main: Color) -> bool:
	var a := 0.4 if b.has("wait") and b.t < b.wait else 1.0
	match b.k:
		"P":   # un piatto: caldo, o bruciato
			if b.get("bru", false):
				n.draw_colored_polygon(B.almond(p, 7, 3, 10), Color("6a6a70"))
				n.draw_circle(p + Vector2(0, -2), 4, Color("2a1a14"))
				n.draw_rect(Rect2(p + Vector2(-1 + sin(b.t * 9) * 2, -9), Vector2(2, 2)), Color("8a8a90", 0.7))
			else:
				n.draw_colored_polygon(B.almond(p, 8, 3, 10), Color("12101c"))
				n.draw_colored_polygon(B.almond(p, 7, 2.4, 10), Color("f0f0f4"))
				n.draw_circle(p + Vector2(0, -2), 4, Color("8a4a22"))
				n.draw_circle(p + Vector2(-1, -3), 1.6, Color("e09050"))
				n.draw_rect(Rect2(p + Vector2(sin(b.t * 6) * 2, -10), Vector2(1, 2)), Color("f5f2ea", 0.8))
			return true
		"c":   # moneta
			n.draw_circle(p, b.r + 1, Color("7a5418"))
			n.draw_circle(p, b.r, Color("e8c86a"))
			n.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(2, 4)), Color("c9a14a"))
			n.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(1, 1)), Color("fff0b0"))
			return true
		"gs":   # gesso
			n.draw_rect(Rect2(p - Vector2(2, 4), Vector2(4, 8)), Color(0.07, 0.06, 0.1, a))
			n.draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 6)), Color(0.96, 0.96, 0.92, a))
			return true
		"m":   # il segno di Fermo
			n.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), Color("2a2a40", a))
			n.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("c8bfff", a))
			n.draw_line(p + Vector2(-3, -3), p + Vector2(3, 3), Color("4a4a68", a), 1.0)
			n.draw_line(p + Vector2(3, -3), p + Vector2(-3, 3), Color("4a4a68", a), 1.0)
			return true
		"tz":   # una tazza di caffè
			var al := clampf(b.t * 4.0, 0.0, 1.0) * clampf((b.life - b.t) * 2.0, 0.0, 1.0)
			n.draw_rect(Rect2(p + Vector2(-6, -4), Vector2(11, 10)), Color(0.07, 0.06, 0.1, al))
			n.draw_rect(Rect2(p + Vector2(-5, -3), Vector2(9, 8)), Color(0.95, 0.95, 0.97, al))
			n.draw_rect(Rect2(p + Vector2(-4, -3), Vector2(7, 2)), Color(0.35, 0.2, 0.12, al))
			n.draw_arc(p + Vector2(5, 1), 2.5, -PI / 2, PI / 2, 6, Color(0.95, 0.95, 0.97, al), 1.0)
			n.draw_rect(Rect2(p + Vector2(-2 + sin(b.t * 5) * 1.5, -9), Vector2(1, 3)), Color(1, 1, 1, al * 0.6))
			return true
		"pt":   # un puntino del soffitto
			B._stella(p, 3.5, Color("fff2b0"))
			return true
	if b.has("rim"):   # un colpo di fuoco rimandato a Brace
		n.draw_circle(p, b.r + 1, Color("fff2b0"))
		n.draw_circle(p, b.r, Color("ffd27a"))
		return true
	return false
