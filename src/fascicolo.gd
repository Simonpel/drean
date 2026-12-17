extends RefCounted
## Menu di pausa: il fascicolo di Ivo. Cambia secondo dove si trova.
## Le scritte piccole in fondo al foglio cambiano a ogni apertura, tranne dove le cose sono vere.

const TABS := ["TASCHE", "ADDOSSO", "APPUNTI", "TASTI", "OPZIONI", "ESCI"]
const PIE := ["Mod. 7/b — da compilare a occhi aperti", "Mod. 7/b — da compilare", "Mod. 7/b — già compilato", "Mod. 7/b — da compilare a occhi chiusi", "Mod. 7/c — vedi Mod. 7/b", "Mod. 7/b — non compilare", "Mod. 7/b — chi compila?"]
const OPT := ["Musica", "Effetti", "Luminosità", "Schermo intero", "Pixel netti", "Tremolio", "Testo veloce", "Righe di scansione", "Sogno leggero", "Lingua · Language"]
const OPK := ["mus", "sfx", "luce", "full", "netti", "shake", "fast", "crt", "easy", "lingua"]   # le prime tre sono barre; l'ultima la lingua
const TABS_EN := ["POCKETS", "WORN", "NOTES", "KEYS", "OPTIONS", "QUIT"]

var M            # menu
var tab := 0
var focus := 0   # 0 linguette, 1 foglio
var sel := 0
var kind := "veglia"
var bg := {}
var t := 0.0     # animazione di apertura
var flip := 1.0  # animazione cambio foglio
var pie := ""
var opens := 0
var esc := 1

func open() -> void:
	var H: Dictionary = G.main.world.H
	if G.map.begins_with("rea"): kind = "reale"
	elif G.fl("cap") == 6: kind = "cartone"
	elif H.has("noblink"): kind = "veglia"
	else: kind = "sogno"
	if not bg.has(kind): bg[kind] = load("res://assets/ui/fascicolo_%s.png" % kind)
	tab = 0
	focus = 0
	sel = 0
	t = 0.0
	flip = 1.0
	opens += 1
	pie = "90.417" if kind == "reale" else PIE[randi() % PIE.size()]
	Snd.sfx("porta", 1.7, 0.5)

func list() -> Array:
	match tab:
		0: return G.inv
		1: return G.bag_eq
		2: return G.notes
		3: return G.RIMAPPA + ["come prima"]
		4: return OPT
		5: return ["Sì", "No"]
	return []

func step(dt: float) -> void:
	t = minf(1.0, t + dt * 5.0)
	flip = minf(1.0, flip + dt * 6.0)
	if t < 0.5: return   # lo stesso tasto che apre non deve anche chiudere
	if focus == 0:
		var d := int(G.hit("dx")) - int(G.hit("sx"))
		if d != 0:
			tab = posmod(tab + d, TABS.size())
			sel = 0
			flip = 0.0
			Snd.sfx("muovi", 0.8)
		if G.hit("occhi") or G.hit("menu"):
			Snd.sfx("porta", 1.4, 0.4)
			M.close()
			return
		if (G.hit("ok") or G.hit("giu")) and not list().is_empty():
			focus = 1
			sel = 1 if tab == 5 else 0
			Snd.sfx("ok")
		return
	var L := list()
	if L.is_empty():
		focus = 0
		return
	sel = mini(sel, L.size() - 1)
	if G.hit("occhi") or G.hit("menu") or (G.hit("su") and sel == 0):
		focus = 0
		Snd.sfx("annulla", 1.0, 0.6)
		if tab == 4: G.save_cfg()
		return
	if G.hit("giu") and sel < L.size() - 1:
		sel += 1
		Snd.sfx("muovi")
	if G.hit("su") and sel > 0:
		sel -= 1
		Snd.sfx("muovi")
	var dx := int(G.hit("dx")) - int(G.hit("sx"))
	match tab:
		0:
			if G.hit("ok"):
				G.heal(G.ITEMS[L[sel]].hp)
				G.inv.remove_at(sel)
				Snd.sfx("cura")
		1:
			if G.hit("ok"):
				G.eq[G.EQUIP[L[sel]].slot] = L[sel]
				Snd.sfx("ok")
		3:
			if G.hit("ok"):
				if sel < G.RIMAPPA.size():
					G.attesa = G.RIMAPPA[sel]   # il prossimo tasto premuto (G._input)
					Snd.sfx("muovi", 1.3)
				else:
					G.tasti_come_prima()
					Snd.sfx("ok")
		4:
			var k: String = OPK[sel]
			if sel < 3 and dx != 0:
				G.cfg[k] = clampf(float(G.cfg[k]) + dx * 0.1, 0, 1)
				Snd.apply()
				Snd.sfx("ok")
			elif k == "lingua" and (dx != 0 or G.hit("ok")):
				G.cambia_lingua()
				Snd.sfx("ok")
			elif sel >= 3 and (dx != 0 or G.hit("ok")):
				G.cfg[k] = not G.cfg[k]
				if k == "full" or k == "netti": G.apply_cfg()
				Snd.sfx("ok")
		5:
			if G.hit("ok"):
				if sel == 0:
					M.close()
					G.main.to_title()
				else:
					focus = 0
					Snd.sfx("annulla")

# ------------------------------------------------------------ disegno
func ink() -> Color:
	return {"veglia": Color("3a3340"), "cartone": Color("3a3028"), "sogno": Color("2a2350"), "reale": Color("2c2a26")}[kind]

func pen() -> Color:
	return {"veglia": Color("2f4a8a"), "cartone": Color("5a4630"), "sogno": Color("5a2f8a"), "reale": Color("26231f")}[kind]

func draw() -> void:
	var e := 1.0 - pow(1.0 - t, 3.0)
	M.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.01, 0.03, e * 0.8))
	var o := Vector2(0, roundf((1.0 - e) * 60.0))
	if kind == "sogno": o.y += roundf(sin(M.t * 1.3) * 1.5)
	M.draw_set_transform(o)
	M.draw_texture(bg[kind], Vector2.ZERO, Color(1, 1, 1, e))
	_tabs()
	_badge()
	var off := roundf((1.0 - flip) * 8.0)
	M.draw_set_transform(o + Vector2(off, 0))
	_sheet(Color(1, 1, 1, flip))
	M.draw_set_transform(Vector2.ZERO)
	# palpebre ai bordi
	var h := 14.0 * e
	for s in [0, 1]:
		var pts := PackedVector2Array()
		for i in 25:
			var x := 480.0 * i / 24.0
			var u := x / 240.0 - 1.0
			pts.append(Vector2(x, h * u * u * 1.9 if s == 0 else 270.0 - h * u * u * 1.9))
		pts.append(Vector2(480, 0 if s == 0 else 270))
		pts.append(Vector2(0, 0 if s == 0 else 270))
		M.draw_colored_polygon(pts, Color(0.02, 0.015, 0.04))

func _tabs() -> void:
	var x := 174.0
	var base: Color = {"veglia": Color("c9a56a"), "cartone": Color("b08a5c"), "sogno": Color("6a5aa0"), "reale": Color("8a7a62")}[kind]
	for i in TABS.size():
		var nome: String = TABS_EN[i] if G.en() else TABS[i]
		var w: float = Txt.width(nome) + 11.0
		var on := i == tab
		var y := 19.0 if on else 23.0
		var c := base.lightened(0.28) if on else base.darkened(0.12)
		M.draw_colored_polygon(PackedVector2Array([Vector2(x, 38), Vector2(x + 3, y), Vector2(x + w - 3, y), Vector2(x + w, 38)]), c)
		M.draw_line(Vector2(x + 3, y), Vector2(x + w - 3, y), c.lightened(0.25))
		if on and focus == 0: M.draw_line(Vector2(x + 5, 35), Vector2(x + w - 5, 35), Color("c8404f"), 2.0)
		Txt.draw(M, Vector2(x + 6, y + 2), nome, ink() if on else Color(ink(), 0.62))
		x += w + 1

func _badge() -> void:
	var k := ink()
	var real := kind == "reale"
	if not real:
		Txt.draw(M, Vector2(60, 57), "DREA N" if kind != "veglia" else "DREAN", Color(1, 1, 1, 0.9))
	var f: Texture2D = G.main.dlg.face_tex("ivo2" if real else G.ivo_face())
	if f and kind != "cartone": M.draw_texture(f, Vector2(80, 80))
	elif f: M.draw_texture(f, Vector2(80, 80), Color(0.55, 0.45, 0.35, 0.35))
	if real:
		Txt.draw(M, Vector2(84, 142), "90.417", Color("d8d4c8"))
	else:
		Txt.center(M, Vector2(108, 141), "LENTI Ivo", k)
		Txt.center(M, Vector2(108, 152), G.bi("matr. 90.417", "no. 90.417"), Color(k, 0.6))
	# l'occhio: quanto è aperto
	var r := clampf(float(G.hp) / G.maxhp, 0.0, 1.0)
	var c := Vector2(108, 175)
	var B = G.main.battle
	var dark := Color("2c2a26") if real else k
	M.draw_colored_polygon(B.almond(c, 26, 1.2 + 10.8 * r), dark)
	if r > 0.06:
		M.draw_colored_polygon(B.almond(c, 24, maxf(0.6, 10.8 * r - 0.8)), Color("f7f4ee"))
		var ir := minf(7.0, 9.5 * r)
		M.draw_circle(c, ir, Color("ff8a3c") if not real else Color("6a5238"))
		M.draw_circle(c, ir * 0.45, Color("120c18"))
	var tc := Color("d8d4c8") if real else k
	Txt.center(M, Vector2(108, 185), "%d / %d" % [G.hp, G.maxhp], tc)
	Txt.draw(M, Vector2(42, 219), G.bi("%d ore", "%d hours") % G.ore, k if not real else Color("241f18"))
	Txt.draw(M, Vector2(42, 231), G.bi("att %d  dif %d", "atk %d  def %d") % [G.atk(), G.def()], Color(k, 0.7))
	# segni a matita rossa di qualcuno
	var s := G.fl("sospetto")
	if not real:
		var red := Color("c8303a", 0.85)
		if s >= 20: M.draw_arc(Vector2(109, 110), 33, 0.4, 6.1, 26, red, 1.0)
		if s >= 40: M.draw_line(Vector2(82, 152), Vector2(136, 150), red, 1.0)
		if s >= 60: Txt.draw(M, Vector2(140, 92), "?", red, -1, 2)
		if s >= 80:
			M.draw_line(Vector2(79, 80), Vector2(137, 137), red, 1.0)
			M.draw_line(Vector2(136, 79), Vector2(80, 138), red, 1.0)
	# cinque righe a matita, e quelle fatte
	for i in 5:
		var p := Vector2(128 + i * 8, 222)
		if i < G.fl("crepe"): M.draw_polyline(PackedVector2Array([p, p + Vector2(-2, 5), p + Vector2(2, 9), p + Vector2(-1, 16)]), Color("d8401a"), 2.0)
		else: M.draw_line(p + Vector2(0, 2), p + Vector2(0, 14), Color(k, 0.4), 1.0)

func _mark(y: float, w: float) -> void:
	M.draw_rect(Rect2(204, y + 1, w + 8, 12), Color(1.0, 0.82, 0.25, 0.55) if kind != "sogno" else Color(1, 0.6, 0.9, 0.4))

func _line(i: int, s: String, on: bool, col: Color) -> void:
	var y := 52.0 + i * 15.0
	if on: _mark(y, Txt.width(s))
	Txt.draw(M, Vector2(208, y), s, col)

func _note(s: String) -> void:
	var ls: PackedStringArray = Txt.wrap(s, 112)
	var h := 12.0 + ls.size() * 13.0
	var y := 232.0 - h
	M.draw_rect(Rect2(304, y + 2, 126, h), Color(0, 0, 0, 0.25))
	M.draw_rect(Rect2(302, y, 126, h), Color("f5e07a") if kind != "reale" else Color("b8b09a"))
	M.draw_rect(Rect2(302, y, 126, 5), Color("e0c95c") if kind != "reale" else Color("a39b86"))
	for i in ls.size(): Txt.draw(M, Vector2(308, y + 7 + i * 13), ls[i], Color("3a3020"))

func _sheet(m: Color) -> void:
	var k := Color(ink(), m.a)
	var b := Color(pen(), m.a)
	var f := focus == 1
	match tab:
		0:
			for i in G.inv.size(): _line(i, G.item_name(G.inv[i]), f and sel == i, k)
			if f and sel < G.inv.size(): _note(G.item_desc(G.inv[sel]))
		1:
			var da := clampi(sel - 10, 0, maxi(0, G.bag_eq.size() - 11)) if f else 0
			for i in range(da, mini(G.bag_eq.size(), da + 11)):
				var it: String = G.bag_eq[i]
				_line(i - da, G.item_name(it), f and sel == i, k)
				if G.eq[G.EQUIP[it].slot] == it: Txt.draw(M, Vector2(188, 52 + (i - da) * 15), "►", Color("c8404f", m.a))
			if f and sel < G.bag_eq.size(): _note(G.item_desc(G.bag_eq[sel]))
		2:
			var all := PackedStringArray()
			var starts := []
			for n in G.notes:
				starts.append(all.size())
				all.append_array(Txt.wrap(G.t(n), 216))
			var first := maxi(0, all.size() - 12)
			if f and sel < starts.size(): first = clampi(starts[sel] - 4, 0, first)
			for i in range(first, mini(all.size(), first + 12)):
				var y := 52.0 + (i - first) * 15.0
				if i in starts: Txt.draw(M, Vector2(189, y), "—", Color(b, m.a * 0.6))
				Txt.draw(M, Vector2(208, y), all[i], b)
		3:
			# i tasti: Z su una riga e poi il tasto nuovo; «come prima» rimette quelli di partenza
			var n: int = G.RIMAPPA.size()
			for i in n + 2:
				var y := 50.0 + i * 14.0
				var on: bool = f and sel == i
				if i == n:
					var cp := G.bi("come prima", "as before")
					if on: _mark(y, Txt.width(cp))
					Txt.draw(M, Vector2(208, y), cp, b)
					continue
				var key: String = "F11" if i == n + 1 else G.tasto(G.RIMAPPA[i])
				var nome: String = G.bi("schermo intero", "fullscreen") if i == n + 1 else G.nome_az(G.RIMAPPA[i])
				if i < n and G.attesa == G.RIMAPPA[i]: key = "..." if int(M.t * 3.0) % 2 == 0 else ""
				var w: float = maxf(16.0, Txt.width(key) + 8.0)
				if on: _mark(y, 42.0 + Txt.width(nome))
				M.draw_rect(Rect2(208, y, w, 13), Color(0.97, 0.96, 0.93, m.a))
				M.draw_rect(Rect2(208, y, w, 13), Color(k, 0.8 * m.a), false, 1.0)
				Txt.center(M, Vector2(208 + w / 2 + 1, y + 1), key, k)
				Txt.draw(M, Vector2(250, y), nome, b if i < n else Color(b, 0.6 * m.a))   # i nomi in colonna, qualunque tasto ci sia
			if f and G.attesa != "": _note(G.bi("Premi il tasto nuovo.", "Press the new key."))
		4:
			for i in OPT.size():
				_line(i, G.t(OPT[i]), f and sel == i, k)
				var y := 52.0 + i * 15.0
				if OPK[i] == "lingua":
					Txt.draw(M, Vector2(340, y), G.nome_lingua(), Color("c8404f", m.a))
				elif i < 3:
					M.draw_rect(Rect2(340, y + 5, 70, 4), Color(k, 0.25 * m.a))
					M.draw_rect(Rect2(340, y + 5, 70.0 * float(G.cfg[OPK[i]]), 4), Color("c8404f", m.a))
				else:
					M.draw_rect(Rect2(340, y + 2, 9, 9), k, false, 1.0)
					if G.cfg[OPK[i]]: Txt.draw(M, Vector2(342, y), "x", Color("c8404f", m.a))
		5:
			Txt.draw(M, Vector2(208, 82), G.bi("Tornare al titolo?", "Back to the title?"), k)
			for i in 2: _line(4 + i, [G.bi("Sì", "Yes"), "No"][i], f and sel == i, k)
	# orario e riga in fondo
	Txt.draw(M, Vector2(364, 46), "4:17" if not (kind == "reale" and G.fl("finale")) else "4:18", Color(k, 0.55 * m.a))
	Txt.draw(M, Vector2(208, 226), G.t(pie), Color(k, 0.4 * m.a))
