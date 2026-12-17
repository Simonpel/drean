extends Node2D
## Tutto quello che si muove da solo: acqua, cielo, pozzanghere, animali, passanti, oggetti animati.

# ------------------------------------------------------------ oggetti animati
class Anim extends Node2D:
	var k := ""
	var t := randf() * 10.0
	var ps: Array = []
	func _process(dt: float) -> void:
		t += dt
		if k in ["fumo", "fornello", "tombino", "comignolo", "barbecue", "falo"]:
			if randf() < dt * 5.0: ps.append([Vector2(randf_range(-3, 3), 0), 1.0, randf_range(-5, 5)])
			for p in ps:
				p[0] += Vector2(p[2] + sin(t * 2) * 4, -14) * dt
				p[1] -= dt * 0.55
			ps = ps.filter(func(p): return p[1] > 0)
		elif k == "fontana":
			for i in 2: if randf() < dt * 30.0: ps.append([Vector2(0, -30), 1.0, Vector2(randf_range(-22, 22), randf_range(-30, -14))])
			for p in ps:
				p[2].y += 110 * dt
				p[0] += p[2] * dt
				p[1] -= dt
			ps = ps.filter(func(p): return p[0].y < -7 and p[1] > 0)
		elif k == "cavi" and randf() < dt * 0.5: ps = [[Vector2(randf_range(-10, 10), -8), 0.25, 0]]
		if k == "cavi":
			for p in ps: p[1] -= dt
			ps = ps.filter(func(p): return p[1] > 0)
		queue_redraw()
	func fire(o: Vector2, w: float, h: float) -> void:
		for i in 4:
			var x := (i - 1.5) * w * 0.5
			var hh := h * (0.55 + 0.45 * absf(sin(t * 9.0 + i * 1.9))) * (1.0 - absf(i - 1.5) * 0.22)
			draw_colored_polygon(PackedVector2Array([o + Vector2(x - w * 0.4, 0), o + Vector2(x + sin(t * 7 + i) * 2, -hh), o + Vector2(x + w * 0.4, 0)]), Color("ff8a3c") if i % 2 == 0 else Color("ffd98a"))
	func smoke(o: Vector2, c: Color) -> void:
		for p in ps: draw_rect(Rect2((o + p[0]).floor() - Vector2(2, 2) * (1.5 - p[1]), Vector2(4, 4) * (1.6 - p[1])), Color(c, p[1] * 0.3))
	func _draw() -> void:
		match k:
			"camino": fire(Vector2(0, -2), 7, 18)
			"falo":
				fire(Vector2(0, -18), 5, 14)
				smoke(Vector2(0, -30), Color("8a8a90"))
			"candela": fire(Vector2(0.5, -13), 1.6, 7)
			"barbecue": smoke(Vector2(0, -22), Color("c8c0b8"))
			"fornello": smoke(Vector2(8, -28), Color("e0dcd4"))
			"tombino": smoke(Vector2(0, -6), Color("a8b0c8"))
			"comignolo": smoke(Vector2(0, -28), Color("8a8a98"))
			"cucitrice":   # l'ago della macchina da cucire, finché lui cuce (a raffiche, come si sente)
				if not G.fl("_cli_letto") and fposmod(t, 4.0) < 2.4: draw_rect(Rect2(2, -19 + int(t * 14) % 2, 1, 2), Color("d8d8e0"))
			"tv":
				var f := int(t * 8) % 5
				draw_rect(Rect2(-9, -18, 14, 11), Color(0.6, 0.9, 0.95, 0.25 + 0.2 * sin(t * 13)))
				draw_rect(Rect2(-9, -18 + f * 2, 14, 2), Color(1, 1, 1, 0.35))
			"scrivania":
				draw_rect(Rect2(-5, -23 + fposmod(t * 3, 6), 8, 1), Color(1, 1, 1, 0.5))
			"monitorgrande":
				draw_rect(Rect2(-29, -32 + fposmod(t * 9, 25), 58, 1), Color(0.8, 0.8, 1, 0.35))
				if fposmod(t, 6.0) > 5.75: draw_rect(Rect2(-20, -27, 40, 19), Color("2f2a5c"))
			"macchina":
				draw_rect(Rect2(-20 + fposmod(t * 14, 38), -40, 2, 16), Color(0.8, 0.75, 1, 0.5))
				draw_rect(Rect2(-18, -15, 6, 4), Color("4ac88a") if int(t * 2) % 2 == 0 else Color("2a6a4a"))
			"macchinetta":
				if int(t * 3) % 7 != 0: draw_rect(Rect2(7, -31, 2, 2), Color("7fffd0"))
				draw_rect(Rect2(-8, -35, 11, 20), Color(0.5, 0.85, 0.9, 0.08 + 0.05 * sin(t * 21)))
			"slot":
				for i in 3: draw_rect(Rect2(-5 + i * 4, -24 + fposmod(t * (9 + i * 4), 6), 1, 2), [Color("c8404f"), Color("4a6aa8"), Color("4a8a55")][i])
				for i in 5: draw_rect(Rect2(-6 + i * 3, -34 + (i % 2), 1, 1), Color("fff0b0") if (int(t * 6) + i) % 3 == 0 else Color("8f6a20"))
			"ventola", "condizionatore":
				var o := Vector2(0, -15) if k == "ventola" else Vector2(-6, -11)
				var r := 8.0 if k == "ventola" else 6.0
				for i in 3:
					var a := t * 11.0 + TAU * i / 3.0
					var v := Vector2(cos(a), sin(a) * (0.6 if k == "ventola" else 1.0)) * r
					draw_line(o, o + v, Color("8a8f9c"), 2.0)
			"antenna":
				if fposmod(t, 1.6) < 0.5: draw_circle(Vector2(0, -58), 3.0, Color(1, 0.2, 0.25, 0.9))
			"pendolo":
				var a := sin(t * 2.4) * 0.5
				draw_rect(Rect2(-5, -29, 11, 23), Color("2c1c14"))
				var e := Vector2(0, -28) + Vector2(sin(a), cos(a)) * 16
				draw_line(Vector2(0, -28), e, Color("c8a04a"), 1.0)
				draw_circle(e, 3, Color("e8c86a"))
			"fontana":
				for p in ps: draw_rect(Rect2(p[0].floor(), Vector2(1, 2)), Color(0.85, 0.97, 1, 0.9))
			"lavatrice":
				for i in 3:
					var a := t * 5.0 + TAU * i / 3.0
					draw_rect(Rect2(Vector2(0, -12) + Vector2.from_angle(a) * 3.5 - Vector2(1, 1), Vector2(3, 2)), [Color("ffffff"), Color("c8dce8"), Color("a8c0d0")][i])
			"cuccetta":
				if int(t * 1.3) % 2 == 0: draw_rect(Rect2(11, -28, 2, 2), Color("8fffc0"))
				draw_rect(Rect2(-11, -25 + (1 if sin(t * 1.6) > 0.6 else 0), 14, 1), Color(0, 0, 0, 0.25))
				draw_rect(Rect2(-11, -11 + (1 if sin(t * 1.4 + 2) > 0.6 else 0), 14, 1), Color(0, 0, 0, 0.25))
			"velo", "culla":
				draw_circle(Vector2(-8, -24) if k == "velo" else Vector2(-8, -24), 4 + sin(t * 2) * 1.5, Color(0.6, 0.5, 1, 0.25))
			"cavi":
				for p in ps: draw_rect(Rect2(p[0], Vector2(2, 2)), Color("ffe9a3"))
			"flebo":
				draw_rect(Rect2(-3, -24 + fposmod(t * 12, 14), 1, 2), Color("8fd8e8"))
			"faretto":
				draw_colored_polygon(PackedVector2Array([Vector2(-4, -20), Vector2(4, -20), Vector2(20 + sin(t * 0.7) * 14, -62), Vector2(-16 + sin(t * 0.7) * 14, -62)]), Color(1, 0.93, 0.7, 0.16))
			"lucernario":
				if int(t * 0.7) % 4 == 0: draw_rect(Rect2(-12 + fposmod(t * 9, 24), -15, 3, 5), Color(0.3, 0.2, 0.1, 0.5))
			"clessidra":
				draw_rect(Rect2(0, -14 + fposmod(t * 8, 6), 1, 2), Color("e8c86a"))
			"casotto":
				if fposmod(t, 4.3) > 4.1 or fposmod(t, 4.3) < 0.05: draw_rect(Rect2(-6, -33, 12, 5), Color(0, 0, 0, 0.6))
			"panni": pass
			"gabbia":
				if fposmod(t, 3.0) < 0.4: draw_rect(Rect2(-9, -13, 2, 1), Color("12101c"))

const ANIMATI := ["cucitrice", "camino", "falo", "candela", "barbecue", "fornello", "tombino", "comignolo", "tv", "scrivania", "monitorgrande", "macchina", "macchinetta", "slot", "ventola", "condizionatore", "antenna", "pendolo", "fontana", "lavatrice", "cuccetta", "velo", "culla", "cavi", "flebo", "faretto", "lucernario", "clessidra", "casotto", "gabbia"]
const ONDEGGIA := {"albero": 1.6, "fiori": 1.0, "pianta": 0.8, "fioriera": 0.8, "ombrellone": 0.9, "bandiera": 2.0, "panni": 1.6, "lanterna": 1.4, "insegna": 0.8, "siepe": 0.4, "orto": 1.0, "tende": 0.7, "sipario": 0.6, "banco": 0.3, "tendone": 0.5}

# ------------------------------------------------------------ animali
class Bestia extends Node2D:
	var k := ""
	var w            # world
	var home := Vector2.ZERO
	var vel := Vector2.ZERO
	var t := randf() * 20.0
	var st := 0      # 0 tranquillo, 1 in fuga
	var tm := 0.0
	var alt := 0.0
	func _process(dt: float) -> void:
		t += dt
		tm -= dt
		var pl: Vector2 = w.player.position if w.player else Vector2(-999, -999)
		match k:
			"piccione", "gabbiano":
				if st == 0:
					if tm <= 0:
						tm = randf_range(0.4, 2.0)
						vel = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * 14 if randf() < 0.5 else Vector2.ZERO
					step(dt)
					if position.distance_to(pl) < 34:
						st = 1
						tm = randf_range(6, 12)
						vel = (position - pl).normalized() * 70 + Vector2(randf_range(-20, 20), -50)
						Snd.sfx("palpebra", 2.2, 0.15)
				else:
					alt += 60 * dt
					position += vel * dt
					if tm <= 0:
						if st == 1 and home.distance_to(pl) > 90:
							st = 0
							position = home
							alt = 0.0
						else: tm = 2.0
			"farfalla":
				position = home + Vector2(sin(t * 0.7) * 46 + sin(t * 2.3) * 10, cos(t * 0.9) * 22 + sin(t * 3.1) * 6)
				alt = 12 + sin(t * 2) * 5
			"falena":
				position = home + Vector2(sin(t * 5.0) * 13 + sin(t * 2.0) * 6, 1)
				alt = 40 + cos(t * 4.2) * 9
			"lucciola":
				position = home + Vector2(sin(t * 0.4) * 60, cos(t * 0.3) * 30)
				alt = 10 + sin(t) * 6
			"granchio":
				if tm <= 0:
					tm = randf_range(0.5, 1.8)
					vel = Vector2([-1, 1, 0].pick_random() * 26, 0)
				if position.distance_to(pl) < 30: vel = Vector2(signf(position.x - pl.x) * 60, 0)
				step(dt)
			"topo":
				if position.distance_to(pl) < 46 and st == 0:
					st = 1
					tm = 1.6
					vel = Vector2(signf(position.x - pl.x + 0.1) * 90, randf_range(-20, 20))
				if st == 1:
					step(dt)
					if tm <= 0: st = 0
				elif tm <= 0:
					tm = randf_range(1, 4)
					vel = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 24
				else: step(dt)
			"coniglio":
				if tm <= 0:
					tm = randf_range(0.8, 2.6)
					vel = Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)) * 36
				if position.distance_to(pl) < 40: vel = (position - pl).normalized() * 70
				if fposmod(t, 1.0) < 0.4:
					step(dt)
					alt = absf(sin(fposmod(t, 1.0) / 0.4 * PI)) * 4
				else: alt = 0
			"carta":
				position += Vector2(26 + sin(t) * 18, sin(t * 2.2) * 9) * dt
				alt = 3 + absf(sin(t * 1.7)) * 9
				if position.x > w.W * 16 + 20: position = Vector2(-20, randf() * w.R * 16)
			"piuma":
				position += Vector2(sin(t * 1.3) * 16, 7 + sin(t * 2.6) * 5) * dt
				alt = 6 + sin(t * 1.3) * 3
				if position.y > w.R * 16 - 10: position = Vector2(randf() * w.W * 16, 30)
			"pesce":
				var fermo: bool = w.id.begins_with("mar") and not G.fl("mar_fatto")
				if not fermo:
					if tm <= 0:
						tm = randf_range(1, 3)
						vel = Vector2(randf_range(-1, 1), randf_range(-0.4, 0.4)) * 22
					var p := position + vel * dt
					if w.k_at(int(p.x / 16), int(p.y / 16)) == 4: position = p
					else: vel = -vel
			"ombra":
				position += Vector2(44, 10) * dt
				if position.x > w.W * 16 + 60: position = Vector2(-60, randf() * w.R * 16)
		queue_redraw()
	func step(dt: float) -> void:
		var p := position + vel * dt
		if not w.tile_solid(int(p.x / 16), int(p.y / 16)): position = p
		else: vel = -vel
	func px(x: float, y: float, a: float, b: float, c: Color) -> void:
		draw_rect(Rect2(floorf(x), floorf(y - alt), a, b), c)
	func _draw() -> void:
		var s := -1.0 if vel.x < 0 else 1.0
		if k not in ["lucciola", "falena", "pesce", "ombra"]: draw_rect(Rect2(-2, 0, 5, 1), Color(0, 0, 0, 0.25))
		match k:
			"piccione", "gabbiano":
				var c := Color("7a8094") if k == "piccione" else Color("f0f2f5")
				if st == 1 and alt < 200:
					var f := 3.0 if int(t * 14) % 2 == 0 else -2.0
					px(-2, -3, 5, 3, c)
					px(-5, -3 - f, 3, 2, c.darkened(0.2))
					px(3, -3 - f, 3, 2, c.darkened(0.2))
				elif st == 0:
					var peck := 2 if fposmod(t, 1.7) < 0.2 else 0
					px(-2, -4, 5, 3, c)
					px(2 * s, -6 + peck, 2, 2, c.darkened(0.25) if k == "piccione" else c)
					px(4 * s, -5 + peck, 1, 1, Color("e0a050"))
					px(-1, -1, 1, 1, Color("c8705a"))
					px(1, -1, 1, 1, Color("c8705a"))
			"farfalla":
				var c: Color = [Color("ffe060"), Color("f08fa8"), Color("ffffff"), Color("8fd0f0")][int(home.x) % 4]
				var f := 1 if int(t * 10) % 2 == 0 else 3
				px(-f, -1, f, 3, c)
				px(1, -1, f, 3, c)
				px(0, -1, 1, 3, Color("3a2a30"))
			"falena":
				px(-1, 0, 3, 1 + int(t * 16) % 2, Color("e0d8c0", 0.8))
			"lucciola":
				var a := 0.4 + 0.6 * absf(sin(t * 1.8))
				draw_circle(Vector2(0, -alt), 5, Color(0.75, 0.85, 1, a * 0.15))
				px(0, 0, 1, 1, Color(0.9, 0.95, 1, a))
			"granchio":
				px(-3, -3, 7, 3, Color("d86a48"))
				px(-5, -4 - int(t * 4) % 2, 2, 2, Color("e07a50"))
				px(4, -4 - int(t * 4 + 1) % 2, 2, 2, Color("e07a50"))
				px(-2, -5, 1, 2, Color("12101c"))
				px(2, -5, 1, 2, Color("12101c"))
			"topo":
				px(-2, -2, 5, 2, Color("5a5060"))
				px(2 * s, -3, 2, 2, Color("6a6072"))
				px(-4 * s, -1, 2, 1, Color("8a6a70"))
			"coniglio":
				px(-3, -4, 6, 4, Color("b0a698"))
				px(2 * s, -6, 3, 3, Color("bcb2a4"))
				px(2 * s, -9, 1, 3, Color("bcb2a4"))
				px(2 * s + 2, -9, 1, 3, Color("bcb2a4"))
				px(-4 * s, -3, 2, 2, Color("f0ece4"))
			"carta":
				var h := 2 + int(absf(sin(t * 2.6)) * 4)
				px(-3, -h, 6, h, Color("f2eee2"))
			"piuma":
				var r := 2 if sin(t * 1.3) > 0 else -2
				px(-3, r, 3, 1, Color("8fa4b4"))
				px(0, 0, 3, 1, Color("a8bac6"))
				px(2, -r, 2, 1, Color("8fa4b4"))
			"pesce":
				draw_rect(Rect2(-4, 0, 8, 2), Color(0.02, 0.1, 0.16, 0.35))
				draw_rect(Rect2(-6 * s - 1, -1, 2, 4), Color(0.02, 0.1, 0.16, 0.35))
			"ombra":
				var f := 2.0 * sin(t * 3)
				draw_colored_polygon(PackedVector2Array([Vector2(-16, -4 + f), Vector2(0, 0), Vector2(16, -4 + f), Vector2(0, 4)]), Color(0, 0, 0, 0.14))

# ------------------------------------------------------------ gestione
var w
var t := 0.0
var rip: Array = []
var acqua: Array = []
var stile := ""
var cielo: Node2D
var gente: Array = []
var lampo := 0.0
var tm := 0.0   # (12/12) tempo che passa solo a occhi chiusi
var fa: Texture2D = load("res://assets/sky_lontano.png")
var vi: Texture2D = load("res://assets/sky_vicino.png")
const STILI := {"mare": "acqua", "grotta": "acqua", "domenica": "nuvole", "domcasa": "nuvole", "nucleo": "stelle", "torre": "statico", "bianco": "nebbia"}

func _ready() -> void:
	cielo = Node2D.new()
	cielo.draw.connect(_draw_cielo)
	var l := CanvasLayer.new()
	l.layer = -5
	add_child(l)
	l.add_child(cielo)

func setup() -> void:
	for c in get_children(): if c is Bestia: c.queue_free()
	rip = []
	gente = []
	acqua = []
	lampo = 0.0
	stile = STILI.get(w.H.get("tiles", ""), "")
	for y in w.R: for x in w.W: if w.k_at(x, y) == 4: acqua.append(Vector2i(x, y))
	for spec in String(w.H.get("life", "")).split(",", false):
		var q := spec.split(":")
		for i in int(q[1]): _bestia(q[0])
	if w.H.has("gente"):
		var q := String(w.H.gente).split(":")
		var n := int(q[1])
		# svuota=1: nella Veglia, capitolo dopo capitolo, c'è sempre meno gente in giro (vanno di sotto, nelle cuccette)
		if w.H.has("svuota"): n = maxi(1, n - int(G.fl("cap") * n / 5.0))
		for i in n: _passante(q[0].split(","), true)
	var am := String(w.H.get("amb", ""))
	if w.H.has("ambif") and not G.cond(w.H.ambif): am = ""
	Snd.amb(am)

func _cella(tipo: String) -> Vector2:
	for i in 60:
		var c := Vector2i(randi() % maxi(1, w.W), randi() % maxi(1, w.R))
		if tipo == "acqua":
			if acqua.is_empty(): return Vector2(-99, -99)
			c = acqua.pick_random()
			return Vector2(c.x * 16 + 8, c.y * 16 + 8)
		if not w.tile_solid(c.x, c.y): return Vector2(c.x * 16 + 8, c.y * 16 + 10)
	return Vector2(-99, -99)

func _bestia(k: String) -> void:
	var b := Bestia.new()
	b.k = k
	b.w = w
	b.home = _cella("acqua" if k == "pesce" else "terra")
	if k == "falena":
		var gl: Array = w.glows.filter(func(g): return is_instance_valid(g))
		if not gl.is_empty(): b.home = gl.pick_random().get_parent().position
	if k in ["ombra", "carta", "piuma"]: b.home = Vector2(randf() * w.W * 16, randf() * w.R * 16)
	b.position = b.home
	if k in ["pesce", "ombra"]: add_child(b)
	else: w.ysort.add_child(b)

func _righe() -> Array:
	var r: Array = []
	for y in w.R:
		var n := 0
		for x in w.W: if w.k_at(x, y) <= 2 and not w.tile_solid(x, y): n += 1
		if n > w.W * 0.75: r.append(y)
	return r

func _passante(tipi: PackedStringArray, start := false) -> void:
	var rr := _righe()
	if rr.is_empty(): return
	var e = w.Ent.new()
	e.type = "gente"
	e.sheet = true
	e.spr = Sprite2D.new()
	e.spr.texture = load("res://assets/chars/%s.png" % tipi[randi() % tipi.size()])
	e.spr.region_enabled = true
	e.spr.offset = Vector2(0, -12)
	e.add_child(e.spr)
	var d := 1 if randf() < 0.5 else -1
	e.vel = Vector2(d * randf_range(22, 40), 0)
	e.dirn = "right" if d > 0 else "left"
	e.position = Vector2((randf() if start else (-0.04 if d > 0 else 1.04)) * w.W * 16, rr.pick_random() * 16 + randf_range(8, 14))
	e.a = {"tipi": tipi}
	w.ysort.add_child(e)
	gente.append(e)

func _process(dt: float) -> void:
	if w == null or w.id == "" or G.main.mode != "world":
		cielo.visible = false
		return
	cielo.visible = w.H.has("sky")
	t += dt
	if w.eyes: tm += dt   # il tempo del mare fermo: passa solo a occhi chiusi
	var fermi: bool = w.H.has("tempo") and w.eyes   # Mercato delle Ore: a occhi chiusi la gente si ferma a metà passo
	for e in gente.duplicate():
		if not is_instance_valid(e):
			gente.erase(e)
			continue
		if fermi: continue
		var ahead: Vector2 = w.player.position - e.position if w.player else Vector2(999, 0)
		var stop: bool = absf(ahead.y) < 10 and ahead.x * signf(e.vel.x) > 0 and absf(ahead.x) < 20
		e.moving = not stop
		if not stop:
			var p: Vector2 = e.position + e.vel * dt
			var cx := int((p.x + signf(e.vel.x) * 6) / 16)
			var cy := int(p.y / 16)
			if w.tile_solid(cx, cy) and cx > 0 and cx < w.W - 1: p.y += 24 * dt * (1 if w.tile_solid(cx, cy - 1) else -1)
			else: e.position.x = p.x
			e.position.y = p.y
			e.frame += dt * 6
		e.upd()
		if e.position.x < -14 or e.position.x > w.W * 16 + 14 or w.k_at(clampi(int(e.position.x / 16), 1, w.W - 2), int(e.position.y / 16)) == 3:
			var tipi = e.a.tipi
			gente.erase(e)
			e.queue_free()
			_passante(tipi)
	if w.H.get("fx", "") == "pioggia" and randf() < dt * 40:
		var p: Vector2 = w.cam + Vector2(randf() * 480, randf() * 270)
		if w.k_at(int(p.x / 16), int(p.y / 16)) <= 2: rip.append([p, 0.0])
	for r in rip: r[1] += dt * 2.6
	rip = rip.filter(func(r): return r[1] < 1.0)
	if w.H.get("sky", "") == "citta":
		lampo = maxf(0, lampo - dt * 2.5)
		if randf() < dt * 0.05: lampo = 1.0
	for g in w.glows:
		if is_instance_valid(g) and g.has_meta("fl"):
			var f: float = g.get_meta("fl")
			g.modulate.a = 0.28 * (1.0 - f * 0.5 * (0.5 + 0.5 * sin(t * 11.0 + g.global_position.x)) - (f * 0.4 if randf() < 0.02 else 0.0))
	queue_redraw()
	cielo.queue_redraw()

func _vis(c: Vector2i) -> bool:
	var p: Vector2 = Vector2(c) * 16 - w.cam
	return p.x > -16 and p.y > -16 and p.x < 480 and p.y < 270

func _draw() -> void:
	if w == null or w.id == "": return
	match stile:
		"acqua":
			# Mareferma: il mare è fermo finché qualcuno lo guarda; a occhi chiusi si muove (e la barca degli scogli con lui)
			var fermo: bool = w.id.begins_with("mar") and not G.fl("mar_fatto")
			var tt := tm if fermo else t
			for c in acqua:
				if not _vis(c): continue
				var h: int = (c.x * 73 + c.y * 151) % 97
				var o := Vector2(c) * 16
				var a := 0.5 + 0.5 * sin(tt * 1.3 + h)
				draw_rect(Rect2(o + Vector2(2 + fposmod(h + tt * 5, 9), 4 + h % 7), Vector2(5, 1)), Color(0.75, 0.92, 1, 0.1 + a * 0.22))
				draw_rect(Rect2(o + Vector2(fposmod(h * 3 - tt * 4, 11), 11), Vector2(3, 1)), Color(0.75, 0.92, 1, 0.08 + (1 - a) * 0.16))
				if w.k_at(c.x, c.y + 1) in [0, 1, 2]:
					var y := 10 + roundf(sin(tt * 1.1 + c.x * 0.5) * 3)
					draw_rect(Rect2(o + Vector2(0, y), Vector2(16, 2)), Color(1, 1, 1, 0.5))
					draw_rect(Rect2(o + Vector2(0, y + 2), Vector2(16, 14 - y)), Color(1, 1, 1, 0.12))
				if w.k_at(c.x, c.y - 1) in [0, 1, 2]: draw_rect(Rect2(o + Vector2(0, 5 + roundf(sin(tt * 1.4 + c.x))), Vector2(16, 1)), Color(1, 1, 1, 0.35))
		"stelle":
			for c in acqua:
				if not _vis(c): continue
				var h: int = (c.x * 73 + c.y * 151) % 97
				if h % 4 == 0: draw_rect(Rect2(Vector2(c) * 16 + Vector2(h % 14, h % 11), Vector2.ONE * (1 + h % 2)), Color(0.85, 0.8, 1, 0.2 + 0.6 * absf(sin(t * 1.3 + h))))
		"statico":
			for c in acqua:
				if not _vis(c): continue
				for i in 3: draw_rect(Rect2(Vector2(c) * 16 + Vector2(randi() % 16, randi() % 16), Vector2(2, 1)), Color(0.6, 0.55, 0.75, 0.25))
		"nebbia":
			for c in acqua:
				if _vis(c) and (c.x + c.y) % 3 == 0: draw_circle(Vector2(c) * 16 + Vector2(8 + sin(t * 0.5 + c.x) * 8, 8 + cos(t * 0.4 + c.y) * 5), 9, Color(0.8, 0.86, 0.9, 0.16))
	for r in rip:
		draw_set_transform(r[0], 0, Vector2(1, 0.45))
		draw_arc(Vector2.ZERO, 1 + r[1] * 6, 0, TAU, 12, Color(0.7, 0.8, 1, 0.45 * (1 - r[1])), 1.0)
		draw_set_transform(Vector2.ZERO)

func _draw_cielo() -> void:
	if w == null or not w.H.has("sky"): return
	var cam: Vector2 = w.cam
	match String(w.H.sky):
		"citta":
			cielo.draw_rect(Rect2(0, 0, 480, 270), Color("0b0d18").lerp(Color("9aa8d8"), lampo * 0.7))
			for i in 5: cielo.draw_rect(Rect2(fposmod(i * 130 + t * 4 - cam.x * 0.05, 620) - 120, 20 + i * 16, 110, 12), Color(0.16, 0.17, 0.26, 0.7))
			var base := 9 * 16 + 24.0 - cam.y * 0.94
			for k in [-1, 0, 1]:
				cielo.draw_texture(fa, Vector2(fposmod(-cam.x * 0.15, 480) + k * 480, base - 170 - 2).floor(), Color(1, 1, 1, 1).lerp(Color(0.4, 0.45, 0.6), lampo))
				cielo.draw_texture(vi, Vector2(fposmod(-cam.x * 0.35, 480) + k * 480, base - 148).floor())
			cielo.draw_rect(Rect2(0, base + 40, 480, 270), Color("10121f"))
		"nuvole":
			cielo.draw_rect(Rect2(0, 0, 480, 270), Color("f5c98a"))
			for i in 9:
				var x := fposmod(i * 97 + t * (3 + i % 3 * 2) - cam.x * 0.2, 620) - 100
				var y := 20 + (i * 53) % 230 - cam.y * 0.1
				for j in 4: cielo.draw_rect(Rect2(floorf(x + j * 14), floorf(y - (j % 2) * 5), 30, 9), Color(1, 0.93, 0.8, 0.5))
		"stelle":
			cielo.draw_rect(Rect2(0, 0, 480, 270), Color("070612"))
			for i in 120:
				var x := fposmod(i * 61.7 - cam.x * (0.1 + i % 3 * 0.1), 480)
				var y := fposmod(i * 37.3 - cam.y * (0.1 + i % 3 * 0.1), 270)
				cielo.draw_rect(Rect2(floorf(x), floorf(y), 1 + i % 2, 1 + i % 2), Color(0.85, 0.8, 1, 0.15 + 0.6 * absf(sin(t * 0.9 + i))))
