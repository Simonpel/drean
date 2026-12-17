extends Node2D
## Esplorazione: carica le mappe da res://data/maps/*.txt, muove Ivo, gestisce porte, incontri e occhi chiusi.

const T := 16
const VARIANTI := {"albero": 3, "roccia": 3, "fiori": 3, "banco": 3}   # (12/12) disegni diversi dello stesso oggetto: assets/props/<nome>_2, _3
const PROPS := {
	"a": ["albero", 1], "l": ["lampione", 1], "p": ["pianta", 1], "d": ["scrivania", 2], "c": ["sedia", 1], "s": ["scaffale", 2], "m": ["macchinetta", 1], "t": ["tavolo", 2],
	"u": ["letto", 2], "v": ["tv", 1], "o": ["ombrellone", 1], "g": ["barca", 3], "k": ["cassa", 1], "n": ["banco", 3], "j": ["slot", 1], "f": ["fiori", 1],
	"h": ["siepe", 1], "r": ["roccia", 1], "i": ["lampada", 1], "e": ["cuccetta", 2], "y": ["colonna", 1], "z": ["cavi", 0], "w": ["finestra", 0], "q": ["quadro", 0],
}
const FLAT := ["cavi", "pozzanghera", "tombino", "conchiglia"]
const GLOW := {"lampione": [Vector2(0, -38), Color("ffe9a3"), 1.5], "lampada": [Vector2(0, -20), Color("ffd98a"), 1.3], "velo": [Vector2(0, -20), Color("8f7fff"), 1.2], "camino": [Vector2(0, -12), Color("ff8a3c"), 1.8], "macchina": [Vector2(0, -30), Color("8f7fff"), 1.8], "culla": [Vector2(0, -20), Color("b8acff"), 2.4], "crepa": [Vector2(0, -20), Color("ff8a3c"), 1.6], "faro": [Vector2(0, -80), Color("ffe9a3"), 2.2], "tv": [Vector2(0, -14), Color("a8e0e8"), 1.0], "monitorgrande": [Vector2(0, -20), Color("6a5fd0"), 1.8], "sveglia": [Vector2(0, -8), Color("ffd98a"), 0.8], "macchinetta": [Vector2(0, -20), Color("7fd0d8"), 0.9], "slot": [Vector2(0, -20), Color("ffb45c"), 0.9], "casotto": [Vector2(0, -30), Color("ffe9a3"), 1.2], "lucernario": [Vector2(0, -14), Color("ffd98a"), 1.7], "antenna": [Vector2(0, -58), Color("ff3040"), 0.7], "lanterna": [Vector2(0, -14), Color("ff7a4a"), 1.2], "candela": [Vector2(0, -16), Color("ffb45c"), 1.1], "falo": [Vector2(0, -22), Color("ff8a3c"), 1.8], "fornello": [Vector2(0, -10), Color("ff8a3c"), 0.8], "faretto": [Vector2(0, -20), Color("ffe9a3"), 1.1], "finestra7": [Vector2(0, -12), Color("8fa8e0"), 1.0], "comodino416": [Vector2(0, -18), Color("ff5a48"), 0.45]}
const FLICK := {"lampione": 0.15, "lampada": 0.15, "tv": 0.9, "camino": 0.7, "falo": 0.8, "candela": 0.8, "crepa": 0.5, "monitorgrande": 0.3, "lanterna": 0.3, "fornello": 0.6, "casotto": 0.5, "antenna": 1.6, "slot": 0.6}
const EYE_MAX := 3.4

class Ent extends Node2D:
	var id = ""
	var type = ""
	var a = {}
	var spr: Sprite2D
	var sheet = false
	var dirn = "down"
	var frame = 0.0
	var moving = false
	var box = Rect2()      # collisione relativa
	var cell = Vector2i.ZERO
	var home = Vector2.ZERO
	var wt = 0.0
	var vel = Vector2.ZERO
	var bob = randf() * 6.0
	# solo i nemici: escono da una pozza d'ombra che ondeggia; si alzano quando vedono Ivo, sprofondano se lui chiude gli occhi
	var tinta = Color("b8acff")
	var sale = 0.0         # 0 accucciato nell'ombra, 1 alzato (insegue)
	var giu = 0.0          # 1 sprofondato a metà (Ivo ha gli occhi chiusi: non lo vede)
	var visto = 0.0        # secondi del «!» quando si accorge di Ivo
	func _draw() -> void:
		if type == "enemy":
			var t: float = bob
			var pts := PackedVector2Array()
			var rx: float = 11.0 + sale * 2.0
			for i in 20:
				var an := TAU * i / 20.0
				var r := 1.0 + 0.13 * sin(an * 3.0 + t * 2.2) + 0.07 * sin(an * 5.0 - t * 3.3)
				pts.append((Vector2(cos(an) * rx * r, sin(an) * 4.0 * r - 1.0)).round())
			draw_colored_polygon(pts, Color(0.04, 0.02, 0.08, 0.66))
			pts.append(pts[0])
			draw_polyline(pts, Color(tinta, 0.3 + 0.25 * sale + 0.45 * giu), 1.0)   # a occhi chiusi il bordo si accende: si sa dov'è
			for k in 4:   # gocce del suo colore che salgono dall'ombra
				var f := fposmod(t * (0.5 + k * 0.08) + k * 0.27, 1.0)
				var x := roundf(sin(k * 2.7 + t * 0.4) * 8.0)
				draw_rect(Rect2(x, roundf(-2.0 - f * (9.0 + sale * 8.0)), 1, 1), Color(tinta, (1.0 - f) * minf(1.0, 0.45 + 0.4 * sale + 0.4 * giu)))
			if visto > 0.0: Txt.shadow(self, Vector2(-2, roundf(-36.0 - sale * 4.0 - (1.0 - minf(1.0, visto * 3.0)) * 4.0)), "!", Color("ffb45c"))
			return
		# nei sopralluoghi: chi era stato svegliato sta lì, fermo, con un'ombra piccola e senza gocce;
		# di chi era stato abbattuto resta una macchia per terra, del suo colore
		if type == "quieto" or type == "macchia":
			var pm := PackedVector2Array()
			var rm: float = 8.0 if type == "quieto" else 12.0
			for i in 16:
				var an := TAU * i / 16.0
				var r := 1.0 + (0.18 * sin(an * 3.0 + float(cell.x)) if type == "macchia" else 0.0)
				pm.append((Vector2(cos(an) * rm * r, sin(an) * 3.5 * r - 1.0)).round())
			draw_colored_polygon(pm, Color(0.04, 0.02, 0.08, 0.5 if type == "quieto" else 0.72))
			if type == "macchia":
				pm.append(pm[0])
				draw_polyline(pm, Color(tinta, 0.22), 1.0)
			return
		if sheet or type == "npc":
			draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.4))
			draw_circle(Vector2.ZERO, 6.5 if type != "enemy" else 9.0, Color(0, 0, 0, 0.28))
			draw_set_transform(Vector2.ZERO)
	func upd() -> void:
		if not sheet: return
		var row = {"down": 0, "left": 1, "right": 1, "up": 2}[dirn] as int
		var fr = [0, 1, 0, 2][int(frame) % 4] as int if moving else 0
		spr.region_rect = Rect2(fr * 16, row * 24, 16, 24)
		spr.flip_h = dirn == "left"

var id := ""
var H := {}
var W := 0
var R := 0
var kind := PackedInt32Array()
var block := PackedByteArray()
var mk := {}           # cella -> carattere
var defs := {}
var ents: Array = []
var player: Ent
var ysort: Node2D
var ground: Sprite2D
var img_open: Image
var tex_open: ImageTexture
var tex_closed: ImageTexture
var glows: Array = []
var frozen := false
var eyes := false
var eye_t := EYE_MAX
var eye_lock := 0.0
var force_eyes := false
var safe := Vector2.ZERO
var grace := 0.0
var shake := 0.0
var parts: Array = []
var over: Node2D
var atlas: Image
var rows_id: Array
var vita
var name_t := 0.0
var emo := {}
var step := 0.0
var cam := Vector2.ZERO
var avanti := Vector2.ZERO   # quanto la telecamera guarda avanti (vedi _camera)
var passo_f := 0             # ultimo fotogramma del passo che ha fatto rumore
var eye_tic := 0.0           # per i due «tic» delle palpebre che stanno per riaprirsi
var noblink_said := {}
var last_title := ""
var ui_cool := 0.0
# (12/12) regole nuove a occhi chiusi, una per Distretto (vedi _moto, _stella, la nebbia in _draw_over)
var zattere: Array = []       # barche di Mareferma: vanno solo a occhi chiusi e ci si sta sopra (moto porta=1)
var carretti: Array = []      # carretti del Mercato: si fermano a occhi chiusi e urtano (moto urta=1)
var fuori := Vector2.ZERO     # l'ultimo punto, a occhi aperti, fuori dalle strade dei carretti
var ingresso := Vector2.ZERO  # dove si è entrati nella mappa: ci riporta il bambino dell'Archivio
var nebbia_v := 0.0           # nebbia=1 (Reparto Bianco): a occhi aperti si vede poco attorno, a occhi chiusi tutto
var nebbia_tex: GradientTexture2D
var urto_cd := 0.0           # dopo un urto, un attimo prima del prossimo
static var map_cache := {}
static var EN := {}    # i nemici (data/enemies.gd), per il colore della loro ombra

func _ready() -> void:
	atlas = (load("res://assets/tiles/atlas.png") as Texture2D).get_image()
	if atlas.is_compressed(): atlas.decompress()
	atlas.convert(Image.FORMAT_RGBA8)
	rows_id = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tiles/atlas.json"))
	ground = Sprite2D.new()
	ground.centered = false
	add_child(ground)
	vita = load("res://src/vita.gd").new()
	vita.w = self
	add_child(vita)
	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	add_child(ysort)
	over = Node2D.new()
	over.draw.connect(_draw_over)
	var l = CanvasLayer.new()
	l.layer = 12
	add_child(l)
	l.add_child(over)
	# la nebbia: anelli netti (niente sfumatura continua), trasparente in mezzo, bianca fuori
	var gr := Gradient.new()
	gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gr.offsets = PackedFloat32Array([0.0, 0.5, 0.64, 0.78, 0.9])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.82), Color(1, 1, 1, 1)])
	nebbia_tex = GradientTexture2D.new()
	nebbia_tex.gradient = gr
	nebbia_tex.width = 128
	nebbia_tex.height = 128
	nebbia_tex.fill = GradientTexture2D.FILL_RADIAL
	nebbia_tex.fill_from = Vector2(0.5, 0.5)
	nebbia_tex.fill_to = Vector2(1.0, 0.5)

# ------------------------------------------------------------ caricamento
static func read_maps() -> Dictionary:
	if not map_cache.is_empty(): return map_cache
	for fn in DirAccess.get_files_at("res://data/maps"):
		if not fn.ends_with(".txt"): continue
		for chunk in FileAccess.get_file_as_string("res://data/maps/" + fn).replace("\r", "").split("\n@@"):
			var c = chunk.trim_prefix("@@")
			if c.strip_edges() == "": continue
			var m = {"rows": [], "defs": {}, "H": {}}
			var part = 0
			var ls = c.split("\n")
			var head = ls[0].strip_edges().split(" ", false)
			m.id = head[0]
			for i in range(1, head.size()):
				var kv = head[i].split("=", true, 1)
				m.H[kv[0]] = kv[1]
			for i in range(1, ls.size()):
				var l = ls[i]
				if l.begins_with("title "):
					m.H["title"] = l.substr(6).strip_edges()
					continue
				if l.begins_with("---"):
					part += 1
					continue
				if part == 1: m.rows.append(l.rstrip("\r"))
				elif part == 2 and l.strip_edges() != "" and not l.begins_with("//"):
					var q = l.strip_edges()
					var key = q.substr(0, 1)
					var w = q.substr(2).strip_edges().split(" ", false)
					var d = {"type": w[0]}
					for k in range(1, w.size()):
						var e = w[k].find("=")
						if e > 0: d[w[k].substr(0, e)] = w[k].substr(e + 1)
						else: d[w[k]] = "1"
					m.defs[key] = d
			map_cache[m.id] = m
	return map_cache

func unload() -> void:
	for c in ysort.get_children():
		ysort.remove_child(c)
		c.queue_free()
	glows = []
	ents = []
	parts = []
	player = null
	id = ""
	ground.texture = null

func k_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= R: return 7
	return kind[y * W + x]

func load_map(mid: String, mark: String) -> void:
	var m: Dictionary = read_maps().get(mid, {})
	if m.is_empty():
		push_error("Mappa mancante: " + mid)
		return
	unload()
	id = mid
	G.map = mid
	G.mark = mark
	H = m.H
	defs = m.defs
	var rows: Array = _sistema(m.rows)
	R = rows.size()
	W = 0
	for r in rows: W = maxi(W, r.length())
	kind = PackedInt32Array()
	kind.resize(W * R)
	block = PackedByteArray()
	block.resize(W * R)
	mk = {}
	var code = {".": 0, ",": 1, "=": 2, "#": 3, "~": 4, "b": 5, "x": 6, " ": 7}
	var plist: Array = []
	var murati: bool = H.has("noblink") and not G.cond(H.noblink)
	for y in R:
		var row: String = rows[y]
		for x in W:
			var c = row[x] if x < row.length() else " "
			var i = y * W + x
			if code.has(c):
				kind[i] = code[c]
				if c == "x" and murati: kind[i] = 3   # dove gli occhi non si possono chiudere è una parete e basta
				continue
			var left = kind[i - 1] if x > 0 else 0
			var nxt = row[x + 1] if x + 1 < row.length() else "."
			var base = left if left <= 2 and x > 0 else (int(code[nxt]) if nxt in [".", ",", "="] else 0)
			if (c == "w" or c == "q") and (row[x - 1] if x > 0 else "#") != ".": base = 3
			if left == 4 and nxt == "~": base = 4
			if defs.has(c) and (defs[c].has("wall") or defs[c].get("on", "") == "#"): base = 3
			if defs.has(c) and defs[c].has("on"): base = code[defs[c].on] if code.has(defs[c].on) else 0
			if defs.has(c) and defs[c].type in ["trig", "enemy"] and y > 0 and kind[i - W] <= 2: base = kind[i - W]
			kind[i] = base
			if defs.has(c) and defs[c].type == "door" and not G.cond(defs[c].get("if", "")): kind[i] = 3
			if defs.has(c) and defs[c].type == "prop": plist.append([c, x, y])
			elif defs.has(c): mk[Vector2i(x, y)] = c
			elif PROPS.has(c): plist.append([c, x, y])
			else: push_error("%s: simbolo '%s' sconosciuto in (%d,%d)" % [mid, c, x, y])
	_bake()
	for p in plist:
		if defs.has(p[0]):
			var d: Dictionary = defs[p[0]]
			if G.cond(d.get("if", "")): _prop(d.id, p[1], p[2], int(d.get("w", "0" if d.has("wall") or d.has("flat") else "1")), d.has("wall"))
		else: _prop(PROPS[p[0]][0], p[1], p[2], PROPS[p[0]][1], PROPS[p[0]][0] in ["finestra", "quadro"])
	_spawn_ents()
	_spawn_player(mark)
	ingresso = player.position
	fuori = player.position
	nebbia_v = 1.0 if H.has("nebbia") else 0.0
	over.queue_redraw()
	eyes = false
	force_eyes = false
	eye_t = EYE_MAX
	avanti = Vector2.ZERO
	emo = {}
	_fx_init()
	vita.setup()
	if H.has("music"): Snd.music(H.music)
	if H.has("title") and last_title != H.title:
		name_t = 3.0
		last_title = H.title
	_camera(1.0)

## Pareggia le righe, chiude il lato destro e aggiunge una fila di muro in cima.
func _sistema(src: Array) -> Array:
	var mx := 0
	for r in src: mx = maxi(mx, r.rstrip(" ").length())
	var out: Array = []
	for r in src:
		var q: String = r.rstrip(" ")
		if q.length() < mx and q.ends_with("#"): q = q + "#".repeat(mx - q.length())
		if q.length() < mx and q.ends_with("~"): q = q + "~".repeat(mx - q.length())
		out.append(q + " ".repeat(mx - q.length()))
	var top: String = out[0]
	var nt := 0
	for q in out:
		if q.count("#") + q.count("w") + q.count("q") > mx * 0.6: nt += 1
		else: break
	if top.count("#") > mx / 2 and not H.has("notop") and nt < 3:
		var cap := ""
		for c in top: cap += c if c == " " or c == "~" else "#"
		out.push_front(cap)
	return out

func top_door(x: int, y: int) -> bool:
	var c := Vector2i(x, y)
	if not mk.has(c): return false
	var d: Dictionary = defs[mk[c]]
	if d.type != "door": return false
	if k_at(x, y) == 3: return false
	return inward(c, d) == Vector2i(0, 1) and (k_at(x, y - 1) == 3 or y == 0)

func is_wall(x: int, y: int) -> bool:
	var k := k_at(x, y)
	return k == 3 or (k == 6 and x_muro(x, y)) or top_door(x, y)

## Un tratto di 'x' è parte di una parete se tocca un muro ai lati (altrimenti è un tramezzo nella stanza).
func x_muro(x: int, y: int) -> bool:
	var a := x
	while k_at(a, y) == 6: a -= 1
	var b := x
	while k_at(b, y) == 6: b += 1
	return k_at(a, y) == 3 and k_at(b, y) == 3 and k_at(x, y - 1) == 3

func low_face(x: int, y: int) -> bool:
	return is_wall(x, y) and k_at(x, y) != 6 and not is_wall(x, y + 1) and k_at(x, y + 1) != 7

## Metà alta di una parete di due file.
func up_face(x: int, y: int) -> bool:
	return is_wall(x, y) and not low_face(x, y) and (low_face(x, y + 1) or (k_at(x, y + 1) == 6 and x_muro(x, y + 1))) and is_wall(x, y - 1) and (is_wall(x - 1, y - 1) or is_wall(x + 1, y - 1) or y == 1)

func _bake() -> void:
	var rid: int = maxi(0, rows_id.find(H.get("tiles", "ufficio")))
	var io := Image.create(W * T, R * T, false, Image.FORMAT_RGBA8)
	var ic := Image.create(W * T, R * T, false, Image.FORMAT_RGBA8)
	var sky: bool = H.has("sky")
	var capc := atlas.get_pixel(8 * T + 3, rid * T + 5)
	for y in R:
		for x in W:
			var k := kind[y * W + x]
			var h := (x * 73 + y * 151 + x * y * 7) % 97
			if k == 7: continue
			var dst := Vector2i(x * T, y * T)
			var co := 0
			var lf := false
			var uf := false
			match k:
				0: co = [0, 1, 2, 3][h % 4]
				1: co = 4 + h % 2
				2: co = 6 + h % 2
				4, 5: co = 12 + h % 2
				6: co = 15
			if k == 3 or top_door(x, y):
				lf = low_face(x, y)
				uf = not lf and up_face(x, y)
				co = 10 + h % 2 if lf or uf else 8 + h % 2
			var src := Rect2i(co * T, rid * T, T, T)
			var giu := 0
			if sky and k == 4 and H.sky == "citta":
				for q in range(1, 6):
					if k_at(x, y - q) <= 2:
						giu = q
						break
					if k_at(x, y - q) != 4: break
			if giu > 0:
				for im in [io, ic]:
					for yy in T: for xx in T: im.set_pixel(dst.x + xx, dst.y + yy, atlas.get_pixel((10 + h % 2) * T + xx, rid * T + 4 + yy % 8).darkened(0.35 + giu * 0.11))
					if giu % 2 == 0 and x % 3 == 1:
						for yy in range(3, 13): for xx in range(4, 12): im.set_pixel(dst.x + xx, dst.y + yy, (Color("ffd98a") if h % 3 else Color("2a2c3a")).darkened(giu * 0.1))
			elif sky and (k == 4 or k == 5): pass
			else: io.blit_rect(atlas, src, dst)
			if k == 5: ic.blit_rect(atlas, Rect2i(14 * T, rid * T, T, T), dst)
			elif k == 6: ic.blit_rect(atlas, Rect2i((h % 4) * T, rid * T, T, T), dst)
			elif sky and k == 4: pass
			else: ic.blit_rect(atlas, src, dst)
			if uf: # parte alta della parete: senza zoccolo
				for im in [io, ic]:
					for yy in [14, 15, 0]:
						for xx in T: im.set_pixel(dst.x + xx, dst.y + yy, atlas.get_pixel(co * T + xx, rid * T + 6 + (yy % 4)))
					for xx in T: im.set_pixel(dst.x + xx, dst.y, capc.darkened(0.35))
			if lf and not (low_face(x, y) and k_at(x, y - 1) != 3 and not is_wall(x, y - 1)) and not uf:
				if is_wall(x, y - 1) and not up_face(x, y - 1):
					for xx in T: for im in [io, ic]: im.set_pixel(dst.x + xx, dst.y, capc.darkened(0.35))
				else:
					for xx in T: for im in [io, ic]: im.set_pixel(dst.x + xx, dst.y, atlas.get_pixel(co * T + xx, rid * T + 5))
			if k == 3 and not lf and not uf: # bordo della cima dei muri
				var li := capc.lightened(0.16)
				for im in [io, ic]:
					for q in T:
						if not is_wall(x - 1, y) and k_at(x - 1, y) != 7: im.set_pixel(dst.x, dst.y + q, li)
						if not is_wall(x + 1, y) and k_at(x + 1, y) != 7: im.set_pixel(dst.x + 15, dst.y + q, li)
						if not is_wall(x, y - 1) and k_at(x, y - 1) != 7: im.set_pixel(dst.x + q, dst.y, li)
			if lf or uf: # spigoli laterali delle facce
				for im in [io, ic]:
					for q in T:
						if not is_wall(x - 1, y): im.set_pixel(dst.x, dst.y + q, im.get_pixel(dst.x, dst.y + q).darkened(0.4))
						if not is_wall(x + 1, y): im.set_pixel(dst.x + 15, dst.y + q, im.get_pixel(dst.x + 15, dst.y + q).darkened(0.4))
			if k == 5:
				for q in 3: io.set_pixel(dst.x + 3 + q * 5, dst.y + 4 + (h + q * 5) % 9, Color("6a5fa8"))
			if (k == 4 or k == 5) and k_at(x, y - 1) in [0, 1, 2]:
				for yy in (9 if sky else 4):
					for xx in T:
						var cc := atlas.get_pixel((h % 4) * T + xx, rid * T + yy).darkened(0.35 + yy * (0.06 if sky else 0.12))
						if sky and yy > 5 + (xx * 7 + h) % 4: continue
						io.set_pixel(dst.x + xx, dst.y + yy, cc)
						if k == 4: ic.set_pixel(dst.x + xx, dst.y + yy, cc)
			if k <= 2 and not top_door(x, y):
				for im in [io, ic]:
					if is_wall(x, y - 1):
						for yy in 4: for xx in T: im.set_pixel(dst.x + xx, dst.y + yy, im.get_pixel(dst.x + xx, dst.y + yy).darkened(0.3 - yy * 0.07))
					if is_wall(x - 1, y):
						for yy in T: for xx in 2: im.set_pixel(dst.x + xx, dst.y + yy, im.get_pixel(dst.x + xx, dst.y + yy).darkened(0.22 - xx * 0.1))
	_macchie(io, ic)

	for c in mk: _porta(io, ic, c, rid)
	img_open = io
	tex_open = ImageTexture.create_from_image(io)
	tex_closed = ImageTexture.create_from_image(ic)
	ground.texture = tex_open

## (12/12) Terreno all'aperto: zone più chiare e più scure larghe qualche casella, col bordo a scacchiera,
## e qualche ciuffo sull'erba. Senza, il prato e la sabbia erano un colore piatto ripetuto.
## Fisso per ogni mappa (niente caso), calcolato a blocchi di 2 pixel perché il caricamento resti svelto.
const MACCHIE := {"domenica": 1, "mare": 2, "citta": 3}   # citta: strada e tetto, sotto la pioggia: chiazze bagnate
## Moltiplicatori di colore [r, g, b] per luce e ombra: l'erba va verso il giallo e verso il blu-verde,
## la sabbia solo verso il caldo e verso il bruno (verso il freddo sembrava una mimetica).
const MACCHIA_COL := {1: [[1.1, 1.06, 0.96], [0.86, 0.93, 0.97]], 2: [[1.04, 1.025, 0.97], [0.95, 0.935, 0.9]], 3: [[1.03, 1.03, 1.035], [0.86, 0.89, 0.96]]}
const MACCHIA_CS := 40.0

func _hv(i: int, j: int, s: int) -> float:
	var n := (i * 374761393 + j * 668265263 + s * 1013904223) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) % 1000) / 1000.0

## Per ogni mappa, una volta per partita: le posizioni (in byte) dei pixel in luce e di quelli in ombra.
static var _macchie_cache := {}

func _macchie(io: Image, ic: Image) -> void:
	var tipo: int = MACCHIE.get(H.get("tiles", ""), 0)
	if tipo == 0: return
	var key := "%s:%dx%d" % [id, W, R]
	if not _macchie_cache.has(key):
		var s := 0
		for ch in id: s = (s * 31 + ch.unicode_at(0)) & 0xffff
		var gw := int(W * T / MACCHIA_CS) + 2
		var gh := int(R * T / MACCHIA_CS) + 2
		var g := PackedFloat32Array()
		g.resize(gw * gh)
		for j in gh: for i in gw: g[j * gw + i] = _hv(i, j, s)
		var lu := PackedInt32Array()
		var om := PackedInt32Array()
		var larg := W * T
		for y in R:
			for x in W:
				if kind[y * W + x] > 1: continue
				for by in 8:
					for bx in 8:
						var px := x * T + bx * 2
						var py := y * T + by * 2
						var gx := px / MACCHIA_CS
						var gy := py / MACCHIA_CS
						var i := int(gx)
						var j := int(gy)
						var fx := gx - i
						var fy := gy - j
						fx = fx * fx * (3.0 - 2.0 * fx)
						fy = fy * fy * (3.0 - 2.0 * fy)
						var n := lerpf(lerpf(g[j * gw + i], g[j * gw + i + 1], fx), lerpf(g[(j + 1) * gw + i], g[(j + 1) * gw + i + 1], fx), fy)
						if n >= 0.34 and n <= 0.62: continue
						for q in 4:
							var ax := px + (q & 1)
							var ay := py + (q >> 1)
							var scac := (ax + ay) % 2 == 0
							if n > 0.66 or (n > 0.62 and scac): lu.append((ay * larg + ax) * 4)
							elif n < 0.3 or (n < 0.34 and scac): om.append((ay * larg + ax) * 4)
		_macchie_cache[key] = [lu, om]
	var idx: Array = _macchie_cache[key]
	# luce più calda, ombra con un altro colore: scurire e basta fa sembrare sporco
	for im in [io, ic]:
		var dat: PackedByteArray = im.get_data()
		for z in 2:
			var m: Array = MACCHIA_COL[tipo][z]
			var m0: float = m[0]
			var m1: float = m[1]
			var m2: float = m[2]
			for p in idx[z]:
				dat[p] = mini(255, int(dat[p] * m0))
				dat[p + 1] = mini(255, int(dat[p + 1] * m1))
				dat[p + 2] = mini(255, int(dat[p + 2] * m2))
		im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, dat)
	if tipo != 1: return
	for y in R:
		for x in W:
			var k := kind[y * W + x]
			var h := (x * 73 + y * 151 + x * y * 7) % 97
			if tipo == 1 and k == 0 and h % 9 == 4:   # ciuffo: tre fili scuri, la punta di sinistra presa dalla luce
				var cx := x * T + 4 + h % 8
				var cy := y * T + 7 + (h / 8) % 6
				for im in [io, ic]:
					var base: Color = im.get_pixel(cx, cy)
					var sc := base.darkened(0.3)
					for o in [Vector2i(-2, 0), Vector2i(-2, -1), Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(2, 0), Vector2i(2, -1)]:
						im.set_pixel(cx + o.x, cy + o.y, sc)
					im.set_pixel(cx - 1, cy - 2, base.lightened(0.14))

## Disegna l'apertura di una porta: arco nel muro in alto, soglia che sfuma nel buio negli altri lati.
func _porta(io: Image, ic: Image, c: Vector2i, rid: int) -> void:
	var d: Dictionary = defs[mk[c]]
	if d.type != "door" or k_at(c.x, c.y) == 3: return
	var dv := inward(c, d)
	var fr := atlas.get_pixel(10 * T + 6, rid * T + 6).lightened(0.22)
	var o := c * T
	var same := func(dx: int, dy: int) -> bool: return mk.get(c + Vector2i(dx, dy), "") == mk[c]
	for im in [io, ic]:
		if dv == Vector2i(0, 1):
			if not top_door(c.x, c.y) or d.has("spr"): continue
			if im == io and k_at(c.x, c.y + 1) == 6: continue   # passaggio nascosto: si vede solo a occhi chiusi
			for yy in range(-9, 16):
				for xx in T:
					var l: bool = not same.call(-1, 0)
					var r: bool = not same.call(1, 0)
					var edge: bool = (l and xx < 2) or (r and xx > 13) or yy < -7
					if o.y + yy < 0: continue
					im.set_pixel(o.x + xx, o.y + yy, fr.darkened(0.1 if yy < -7 else 0.0) if edge else Color(0.02, 0.02, 0.035).lerp(atlas.get_pixel(xx, rid * T + (yy + 16) % 16), clampf((yy - 2) / 18.0, 0, 0.7)))
		else:
			var wall_side: bool = is_wall(c.x - 1, c.y) or is_wall(c.x + 1, c.y) or same.call(-1, 0) or same.call(1, 0) if dv.y != 0 else is_wall(c.x, c.y - 1) or is_wall(c.x, c.y + 1) or same.call(0, -1) or same.call(0, 1)
			if not wall_side or d.has("spr"): continue
			for yy in T:
				for xx in T:
					var f: float = yy / 16.0 if dv == Vector2i(0, -1) else ((15 - xx) / 16.0 if dv == Vector2i(1, 0) else xx / 16.0)
					var p: Color = im.get_pixel(o.x + xx, o.y + yy).lerp(Color(0.02, 0.02, 0.035), clampf(f * 1.15, 0, 1))
					if dv.y != 0 and ((not same.call(-1, 0) and xx < 2) or (not same.call(1, 0) and xx > 13)): p = fr.darkened(0.25)
					if dv.x != 0 and ((not same.call(0, -1) and yy < 2) or (not same.call(0, 1) and yy > 13)): p = fr.darkened(0.25)
					im.set_pixel(o.x + xx, o.y + yy, p)
func _prop(nm: String, x: int, y: int, foot: int, wall := false) -> Ent:
	if nm == "-":
		for k in foot: block[y * W + x + k] = 1
		return null
	var e = Ent.new()
	e.type = "prop"
	e.spr = Sprite2D.new()
	var vn: int = VARIANTI.get(nm, 1)
	if nm == "banco" and H.get("tiles", "") != "mercato": vn = 1   # orologi e barattoli solo al Mercato delle Ore: fuori (pasticceria, molo) resta la bancarella di sempre
	var pv := (x * 7 + y * 13 + (x * y) % 5) % vn   # (12/12) albero, roccia, fiori: la variante dipende dal posto, sempre la stessa
	e.spr.texture = load("res://assets/props/%s.png" % (nm if pv == 0 else "%s_%d" % [nm, pv + 1]))
	var s = e.spr.texture.get_size()
	e.spr.offset = Vector2(0, -s.y / 2.0)
	e.add_child(e.spr)
	e.position = Vector2(x * T + maxi(1, foot) * T / 2.0, y * T + (T - 1)) if not wall else Vector2(x * T + T / 2.0, y * T + 9)
	if nm in FLAT: e.z_index = -1
	_anima(e, nm)
	ysort.add_child(e)
	for k in foot:
		if x + k < W: block[y * W + x + k] = 1
	if GLOW.has(nm): _glow(e, GLOW[nm][0], GLOW[nm][1], GLOW[nm][2])
	return e

var cur_nm := ""
func _anima(e: Ent, nm: String) -> void:
	cur_nm = nm
	if nm in vita.ANIMATI:
		var a = vita.Anim.new()
		a.k = nm
		e.add_child(a)
	if vita.ONDEGGIA.has(nm):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/shaders/vento.gdshader")
		m.set_shader_parameter("forza", vita.ONDEGGIA[nm])
		m.set_shader_parameter("fase", randf() * 6.0)
		e.spr.material = m

func _glow(par: Node2D, p: Vector2, c: Color, sc: float) -> void:
	var g = Sprite2D.new()
	g.texture = load("res://assets/glow.png")
	g.position = p
	g.scale = Vector2.ONE * sc * 1.3
	g.modulate = Color(c, 0.28)
	var mt = CanvasItemMaterial.new()
	mt.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mt
	g.z_index = 1
	if FLICK.has(cur_nm): g.set_meta("fl", FLICK[cur_nm])
	par.add_child(g)
	glows.append(g)

func _spawn_ents() -> void:
	for cell in mk:
		_spawn(cell, mk[cell])
	zattere = ents.filter(func(e): return e.type == "moto" and e.a.has("porta"))
	carretti = ents.filter(func(e): return e.type == "moto" and e.a.has("urta"))

func _spawn(cell: Vector2i, c: String) -> void:
	var d: Dictionary = defs[c]
	if not G.cond(d.get("if", "")): return
	# o=a;b : basta una delle condizioni
	if d.has("o") and not Array(d.o.split(";")).any(func(q): return G.cond(q)): return
	match d.type:
		"door", "trig":
			if d.has("spr") and mk.get(cell - Vector2i(1, 0), "") != c:
				var pe = _prop(d.spr, cell.x, cell.y, 0)
				pe.id = c
				ents.append(pe)
			# nelle mappe buie le uscite hanno un po' di luce: si vede dove andare senza dirlo (una per porta larga)
			if d.type == "door" and float(H.get("dark", "0")) >= 0.45 and mk.get(cell - Vector2i(1, 0), "") != c and k_at(cell.x, cell.y) != 3:
				var lu = Ent.new()
				lu.type = "prop"
				lu.id = c
				lu.cell = cell
				var larga := 1
				while mk.get(cell + Vector2i(larga, 0), "") == c: larga += 1
				lu.position = Vector2(cell.x * T + larga * T / 2.0, cell.y * T + 8) + Vector2(inward(cell, d)) * 6.0
				ysort.add_child(lu)
				ents.append(lu)
				cur_nm = ""
				_glow(lu, Vector2.ZERO, Color("ffe2b0"), 0.8)
			return
		"spawn": return
	var e = Ent.new()
	e.id = c
	e.type = d.type
	e.a = d
	e.cell = cell
	e.position = Vector2(cell.x * T + T / 2.0, cell.y * T + 13)
	e.home = e.position
	e.spr = Sprite2D.new()
	var tp = ""
	match d.type:
		"npc":
			tp = "res://assets/chars/%s.png" % d.spr
			e.dirn = d.get("dir", "down")
		"enemy":
			var kk := G.fl("k_%s_%s" % [id, c])   # 1 svegliato, 2 abbattuto (prima del 12/12 sempre 1)
			if kk > 0:
				# nei sopralluoghi e dopo il finale si vede com'è andata: chi è stato svegliato è ancora lì, tranquillo;
				# di chi è stato abbattuto resta una macchia. Altrimenti non c'è più.
				if not (G.fl("visita") or G.fl("dopo")) or (id.begins_with("rea") or id.begins_with("nuc")):
					e.free()
					return
				e.type = "quieto" if kk == 1 else "macchia"
			# sulle mappe: alto come una persona, dentro la sua ombra (vedi Ent._draw e _enemy)
			tp = "res://assets/enemies/mappa_%s.png" % d.id
			if not ResourceLoader.exists(tp): tp = "res://assets/enemies/mini_%s.png" % d.id
			if e.type == "macchia": tp = ""
			if EN.is_empty(): EN = load("res://data/enemies.gd").DATA
			e.tinta = Color(EN.get(d.id, {}).get("col", "b8acff"))
		"save": tp = "res://assets/props/sveglia.png"
		"chest": tp = "res://assets/props/valigetta%s.png" % ("2" if G.fl("c_%s_%s" % [id, c]) else "")
		"lever": tp = "res://assets/props/leva%s.png" % ("2" if G.fl(d.flag) else "")
		"obj":
			tp = "res://assets/props/%s.png" % d.spr if d.has("spr") else ""
			# alt=condizione:sprite : se la condizione vale, un altro oggetto nello stesso posto
			# (più alternative separate da virgole: vince la prima che vale)
			if d.has("alt"):
				for q in String(d.alt).split(","):
					if G.cond(q.get_slice(":", 0)):
						tp = "res://assets/props/%s.png" % q.get_slice(":", 1)
						break
		"eco": tp = "res://assets/props/%s.png" % d.spr   # com'era prima: si vede solo a occhi chiusi
		"moto": tp = "res://assets/props/%s.png" % d.spr   # barca o carretto (vedi _moto)
		"stella": tp = "res://assets/chars/%s.png" % d.get("spr", "bimbo")   # chi conta, nell'Archivio (vedi _stella)
	if tp != "":
		e.spr.texture = load(tp)
		var s = e.spr.texture.get_size()
		if d.type in ["npc", "stella"] and s == Vector2(48, 72):
			e.sheet = true
			e.spr.region_enabled = true
			s = Vector2(16, 24)
		e.spr.offset = Vector2(0, -s.y / 2.0 - float(d.get("su", "0")))   # su=N: appoggiato su un mobile, N pixel più in alto
	var fw = int(d.get("w", "1"))
	if (d.type == "obj" or d.type == "moto") and fw > 1: e.position.x += (fw - 1) * T / 2.0
	if d.type == "obj" or d.type == "eco": e.position.y = cell.y * T + 15
	if d.has("wall"): e.position.y = cell.y * T + int(d.get("giu", "10"))
	e.position.x += float(d.get("dx", "0"))
	e.add_child(e.spr)
	e.box = Rect2(-7 * fw, -10, 14 * fw, 12) if not (d.type in ["enemy", "eco", "moto", "stella"] or d.has("flat")) else Rect2()
	if d.type == "eco": e.spr.visible = false
	if d.type == "moto":
		if d.has("porta"):
			# la barca: il pavimento è la sua casella; sta un po' più in alto nell'ordine di disegno, così Ivo ci sta sopra
			e.position.y = cell.y * T + 2
			e.spr.offset.y = 13.0 - e.spr.texture.get_size().y / 2.0
		e.home = e.position
		e.vel = Vector2(float(d.get("v", "36")), 0)
		e.frame = 0.0
		e.spr.flip_h = e.vel.x > 0 and d.has("urta")   # il carretto ha le stanghe a sinistra: va a sinistra com'è disegnato
	if d.type == "stella": e.spr.modulate = Color(0.13, 0.09, 0.22)
	if d.has("flat") and d.type != "obj": e.z_index = -1   # un oggetto piatto (i disegni) non blocca ma resta sopra il pavimento
	ysort.add_child(e)
	ents.append(e)
	e.upd()
	if e.type == "enemy" or e.type == "quieto": _enemy_spr(e)
	if e.type == "quieto": e.spr.modulate = Color(0.88, 0.88, 0.96, 0.9)
	if e.type == "macchia": e.z_index = -1
	var nm: String = d.get("spr", "") if d.type == "obj" else ("sveglia" if d.type == "save" else "")
	_anima(e, nm)
	if GLOW.has(nm): _glow(e, GLOW[nm][0], GLOW[nm][1], GLOW[nm][2])
	elif d.get("spr", "") == "pim": _glow(e, Vector2(0, -16), Color("ffe9a3"), 1.2)

## Ricrea le entità (dopo un cambio di flag) senza spostare Ivo.
func refresh() -> void:
	var keep = {}
	for e in ents: keep[e.id + str(e.cell)] = [e.position, e.dirn, e.frame, e.vel, e.wt]
	for e in ents: e.free()
	ents = []
	_spawn_ents()
	for e in ents:
		var k: String = e.id + str(e.cell)
		if keep.has(k) and e.type == "npc":
			e.position = keep[k][0]
			e.dirn = keep[k][1]
			e.upd()
		elif keep.has(k) and e.type in ["moto", "stella"]:   # la barca non torna al suo posto mentre Ivo ci sta sopra
			e.position = keep[k][0]
			e.frame = keep[k][2]
			e.vel = keep[k][3]
			e.wt = keep[k][4]

func _spawn_player(mark: String) -> void:
	player = Ent.new()
	player.type = "player"
	player.sheet = true
	player.spr = Sprite2D.new()
	player.spr.texture = load("res://assets/chars/%s.png" % G.ivo_spr(H.get("ivo", "")))
	player.spr.region_enabled = true
	player.spr.offset = Vector2(0, -12)
	player.add_child(player.spr)
	ysort.add_child(player)
	var cell = Vector2i(W / 2, R / 2)
	var found = false
	for c in mk:
		if mk[c] == mark:
			cell = c
			found = true
			break
	if not found: push_error("Segno '%s' mancante in %s" % [mark, id])
	var d: Dictionary = defs.get(mark, {})
	var dv = Vector2i(0, 1)
	if d.get("type", "") == "door" or d.get("type", "") == "save" or d.get("type", "") == "obj":
		dv = inward(cell, d)
		cell += dv
	elif d.has("dir"): dv = {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}[d.dir]
	player.position = Vector2(cell.x * T + 8, cell.y * T + 11)
	player.dirn = "down" if dv.y > 0 else ("up" if dv.y < 0 else ("left" if dv.x < 0 else "right"))
	player.upd()
	safe = player.position

func inward(c: Vector2i, d: Dictionary) -> Vector2i:
	if d.has("dir"): return {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}[d.dir]
	if c.y == 0: return Vector2i(0, 1)
	if c.y == R - 1: return Vector2i(0, -1)
	if c.x == 0: return Vector2i(1, 0)
	if c.x == W - 1: return Vector2i(-1, 0)
	for v in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		if not tile_solid(c.x + v.x, c.y + v.y): return v
	return Vector2i(0, 1)

# ------------------------------------------------------------ collisioni
func tile_solid(x: int, y: int) -> bool:
	var k = k_at(x, y)
	if k == 3 or k == 4 or k == 7: return true
	if k == 5 and not eyes: return true
	if k == 6 and not eyes: return true
	if x >= 0 and y >= 0 and x < W and y < R and block[y * W + x]: return true
	return false

func free_at(p: Vector2, who: Ent) -> bool:
	var r = Rect2(p.x - 5, p.y - 5, 10, 6)
	for y in range(int(floor(r.position.y / T)), int(floor((r.end.y - 0.01) / T)) + 1):
		for x in range(int(floor(r.position.x / T)), int(floor((r.end.x - 0.01) / T)) + 1):
			if tile_solid(x, y):
				# sull'acqua, dove c'è una barca, si cammina (anche a occhi aperti: la barca allora è ferma)
				if k_at(x, y) == 4 and who == player and _galleggia(Rect2(x * T, y * T, T, T).intersection(r)): continue
				return false
	for e in ents:
		if e == who or e.box.size.x <= 0: continue
		if Rect2(e.position + e.box.position, e.box.size).intersects(r): return false
	return true

func move(e: Ent, v: Vector2) -> bool:
	var ok = false
	if v.x != 0:
		var p = e.position + Vector2(v.x, 0)
		if free_at(p, e):
			e.position = p
			ok = true
		elif e == player and v.y == 0: ok = _scivola(e, Vector2(v.x, 0), Vector2(0, 1))
	if v.y != 0:
		var p = e.position + Vector2(0, v.y)
		if free_at(p, e):
			e.position = p
			ok = true
		elif e == player and v.x == 0: ok = _scivola(e, Vector2(0, v.y), Vector2(1, 0))
	return ok

## Arrivando storti contro uno stipite o l'angolo di un muro, Ivo scivola di lato (fino a 6 pixel) invece di fermarsi:
## prima doveva riallinearsi a mano per entrare in una porta (è largo 10 pixel, una porta 16).
func _scivola(e: Ent, avanti_v: Vector2, lato: Vector2) -> bool:
	var sp := avanti_v.length()
	for d in range(1, 7):
		for s in [-1.0, 1.0]:
			if free_at(e.position + lato * s * d + avanti_v, e):
				var q: Vector2 = e.position + lato * s * minf(sp, d)
				if free_at(q, e):
					e.position = q
					return true
	return false

## I passi: un rumore piano a ogni appoggio del piede, diverso per zona (e di vetro sui ponti che si vedono a occhi chiusi).
const PASSI := {"casa": "legno", "domcasa": "legno", "mercato": "legno", "domenica": "erba", "mare": "sabbia", "grotta": "sabbia", "nucleo": "sabbia"}
func _passo() -> void:
	var fr := int(player.frame) % 4
	if fr == passo_f: return
	passo_f = fr
	if fr != 1 and fr != 3: return
	var c := Vector2i((player.position / T).floor())
	var tipo: String = "vetro" if k_at(c.x, c.y) in [5, 6] else PASSI.get(H.get("tiles", ""), "duro")
	Snd.sfx("passo_" + tipo, 1.0, 0.32 if tipo != "vetro" else 0.4)

func _dirname(v: Vector2) -> String:
	if absf(v.x) > absf(v.y): return "right" if v.x > 0 else "left"
	return "down" if v.y > 0 else "up"

# ------------------------------------------------------------ ciclo
## Gira a ogni fotogramma dello schermo (non 60 volte al secondo): su un monitor veloce Ivo, la telecamera e gli animali
## si muovono insieme e senza scatti. Tutto qui dentro usa dt.
func _process(dt: float) -> void:
	if id == "" or player == null or G.main.mode != "world": return
	dt = minf(dt, 0.1)   # un intoppo del computer (un fotogramma lunghissimo) non deve consumare gli occhi chiusi né far saltare Ivo
	grace = maxf(0.0, grace - dt)
	urto_cd = maxf(0.0, urto_cd - dt)
	name_t = maxf(0.0, name_t - dt)
	shake = maxf(0.0, shake - dt * 10.0)
	var busy: bool = G.main.busy() or frozen
	player.moving = false
	ui_cool = 0.16 if busy else maxf(0.0, ui_cool - dt)
	if not busy: _control(dt)
	_eyes(dt, busy)
	_eco(dt, busy)
	for e in ents:
		if e.type == "npc": _npc(e, dt, busy)
		elif e.type == "enemy" and not busy: _enemy(e, dt)
		elif e.type == "quieto": _quieto(e, dt)
		elif e.type == "moto": _moto(e, dt, busy)
		elif e.type == "stella": _stella(e, dt, busy)
		elif e.type == "save" or e.type == "chest": e.spr.position.y = 0.0
		if not is_instance_valid(e) or player == null: break
	if player == null: return
	if not carretti.is_empty() and not eyes and not _in_strada(player.position): fuori = player.position
	nebbia_v = move_toward(nebbia_v, (0.0 if eyes else 1.0) if H.has("nebbia") else 0.0, dt * 3.0)
	player.upd()
	_camera(dt)
	_fx(dt)
	over.queue_redraw()

func _control(dt: float) -> void:
	if G.hit("menu") and ui_cool <= 0.0 and not eyes and not H.has("nopausa"):   # a occhi chiusi no: aprendoli si cadrebbe; nel prologo non c'è ancora un fascicolo
		G.main.menu.open_pause()
		return
	var v = G.dir()
	if v.length() > 0.2:
		v = v.normalized()
		player.dirn = _dirname(v) if absf(absf(v.x) - absf(v.y)) > 0.2 or not player.moving else player.dirn
		player.moving = true
		var corre := Input.is_action_pressed("corri")
		player.frame += dt * (12.0 if corre else 8.0)
		move(player, v * (132.0 if corre else 88.0) * dt)
		step += dt
		_passo()
	var cell = Vector2i((player.position / T).floor())
	var k = k_at(cell.x, cell.y)
	if k <= 2 and not eyes: safe = player.position
	if mk.has(cell):
		var d: Dictionary = defs[mk[cell]]
		if d.type == "door" and G.cond(d.get("if", "")):
			if d.has("need") and not G.cond(d.need):
				player.position -= Vector2(inward(cell, d)) * -8.0
				if d.has("lock"): G.main.dlg.run(d.lock)
				return
			Snd.sfx("porta")
			var t: PackedStringArray = d.to.split(":")
			frozen = true
			if d.has("dlg"): await G.main.dlg.run(d.dlg)
			G.main.warp(t[0], t[1])
			return
		if d.type == "trig" and G.cond(d.get("if", "")):
			var fk = "t_%s_%s" % [id, mk[cell]]
			if not G.fl(fk):
				G.f[fk] = 1
				G.main.dlg.run(d.dlg)
				return
	if G.hit("ok") and ui_cool <= 0.0: _interact()

func _interact() -> void:
	var dv: Vector2 = {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[player.dirn]
	var best: Ent = null
	var bd = 999.0
	for e in ents:
		if e.type in ["prop", "enemy", "eco", "quieto", "macchia", "moto", "stella"]: continue
		var fw = int(e.a.get("w", "1"))
		var r = Rect2(e.position + Vector2(-8 * fw, -12), Vector2(16 * fw, 16))
		for k in [6.0, 12.0, 18.0]:
			var p: Vector2 = player.position + Vector2(0, -2) + dv * k
			if r.grow(2).has_point(p):
				var ds: float = p.distance_to(e.position) + k
				if ds < bd:
					bd = ds
					best = e
	if best == null: return
	var D = G.main.dlg
	match best.type:
		"npc":
			var ov = best.dirn
			best.dirn = _dirname(player.position - best.position)
			best.moving = false
			best.upd()
			await D.run(best.a.dlg)
			if is_instance_valid(best) and best.a.has("dir"):
				best.dirn = ov
				best.upd()
		"obj": D.run(best.a.dlg)
		"save":
			G.mark = best.id
			G.hp = G.maxhp
			Snd.sfx("salva")
			if best.a.has("dlg"): await D.run(best.a.dlg)
			else: await D.say("", "Una sveglia a molla.")
			# nei sopralluoghi (e da Andrea, dopo il finale) la sveglia riporta su
			if G.fl("visita") or (G.fl("dopo") and id.begins_with("nuc")):
				var qui := id
				await D.run("vis_sveglia")
				if id != qui:
					D.active = false
					D.showing = false
					return
			D.active = false
			D.showing = false
			G.main.menu.save_prompt()
		"chest":
			var fk = "c_%s_%s" % [id, best.id]
			if G.fl(fk): return
			if best.a.has("ore"):
				G.f[fk] = 1
				G.ore += int(best.a.ore)
				Snd.sfx("oggetto")
				D.active = true
				await D.say("", G.bi("%s ore.", "%s hours.") % best.a.ore)
			else:
				if not G.give(best.a.item):
					await D.say("", "Non mi ci sta.")
				else:
					G.f[fk] = 1
					Snd.sfx("oggetto")
					var it: String = best.a.item
					await D.say("", "%s." % G.item_name(it))
			D.active = false
			D.showing = false
			refresh()
		"lever":
			G.f[best.a.flag] = 0 if G.fl(best.a.flag) else 1
			Snd.sfx("leva")
			if best.a.has("dlg"): await D.run(best.a.dlg)
			refresh()

func _eyes(dt: float, busy: bool) -> void:
	eye_lock = maxf(0.0, eye_lock - dt)
	var want = force_eyes
	if not busy and ui_cool <= 0.0 and Input.is_action_pressed("occhi") and eye_lock <= 0.0:
		if H.has("noblink") and not G.cond(H.noblink):
			var lab: String = H.get("occhi", "occhi_veglia")   # occhi=etichetta: chi pensa cosa, chiudendoli (nel prologo è la bambina)
			if G.hit("occhi") and not noblink_said.has(lab):
				noblink_said[lab] = 1
				G.main.dlg.run(lab)
		elif G.fl("sa_occhi"): want = true
	if want and not force_eyes:
		eye_t -= dt
		# due «tic» quando sta per finire (a 1 s e a mezzo secondo), così non si cade dal ponte senza saperlo
		for soglia in [1.0, 0.5]:
			if eye_t <= soglia and eye_tic > soglia: Snd.sfx("blip", 0.75 if soglia > 0.6 else 0.6, 0.5)
		eye_tic = eye_t
		var cella := Vector2i((player.position / T).floor())
		var lim := -0.3 if k_at(cella.x, cella.y) in [5, 6] else 0.0   # sopra un ponte un attimo in più, per scendere
		if eye_t <= lim:
			want = false
			eye_lock = 0.8
			eye_t = 0.0
	else:
		eye_t = minf(EYE_MAX, eye_t + dt * 2.2)
		eye_tic = eye_t
	if want != eyes:
		eyes = want
		ground.texture = tex_closed if eyes else tex_open
		Snd.sfx("palpebra" if eyes else "apri", 1.0, 0.7)
		if not eyes:
			var cell = Vector2i((player.position / T).floor())
			var bad = k_at(cell.x, cell.y) in [5, 6]
			if bad or not free_at(player.position, player): _fall(k_at(cell.x, cell.y) == 5)

## Com'era prima: compare a scatti un momento dopo aver chiuso gli occhi, ogni tanto salta un fotogramma,
## sparisce appena si riaprono. La prima volta che lo si è visto davvero, riaprendo gli occhi, Ivo nota una cosa (dlg=).
func _eco(dt: float, busy: bool) -> void:
	for e in ents:
		if e.type != "eco": continue
		if eyes:
			e.wt += dt
			var t: float = e.wt
			e.spr.visible = t > 0.25 and not (t < 0.55 and int(t * 22.0) % 3 == 0) and fmod(t + e.bob, 2.7) > 0.05
			continue
		if e.wt > 0.9 and e.a.has("dlg") and not busy and player and player.position.distance_to(e.position) < 120:
			var fk := "t_eco_%s_%s" % [id, e.id]
			if not G.fl(fk):
				G.f[fk] = 1
				G.main.dlg.run(e.a.dlg)
		e.wt = 0.0
		e.spr.visible = false

func _fall(void_fall: bool) -> void:
	frozen = true
	Snd.sfx("cado" if void_fall else "annulla")
	if void_fall:
		var tw = create_tween()
		tw.tween_property(player, "scale", Vector2(0.1, 0.1), 0.4)
		await tw.finished
	await G.main.eye(false, 0.15)
	if player == null: return
	player.scale = Vector2.ONE
	player.position = safe
	await G.main.eye(true, 0.2)
	frozen = false
	if void_fall and not G.fl("_hf"):   # la prima volta si dice cos'è successo
		G.f["_hf"] = 1
		G.main.dlg.run("pro_caduta")

func _npc(e: Ent, dt: float, busy: bool) -> void:
	e.bob += dt
	if not e.sheet:
		e.spr.position.y = roundf(sin(e.bob * 3.0) * 1.2)
		return
	e.spr.position.y = -1.0 if fmod(e.bob, 2.6) < 0.3 and not e.moving else 0.0
	if not busy and not e.a.has("wander") and not e.a.has("fisso"):
		e.wt -= dt
		if e.wt <= 0:
			e.wt = randf_range(2.0, 6.0)
			e.dirn = e.a.get("dir", "down") if randf() < 0.55 else ["left", "right", "down"].pick_random()
	if e.a.has("wander") and not busy:
		e.wt -= dt
		if e.wt <= 0:
			e.wt = randf_range(0.6, 2.2)
			e.vel = [Vector2.ZERO, Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)].pick_random()
			if e.position.distance_to(e.home) > 30: e.vel = (e.home - e.position).normalized()
		e.moving = e.vel.length() > 0.1
		if e.moving:
			e.dirn = _dirname(e.vel)
			var p = e.position + e.vel * 28.0 * dt
			if free_at(p, e) and p.distance_to(player.position) > 15: e.position = p
			else: e.moving = false
			e.frame += dt * 6.0
	elif busy and not e.a.has("_walk"): e.moving = false
	e.upd()

func _enemy(e: Ent, dt: float) -> void:
	e.bob += dt
	var to = player.position - e.position
	var v = Vector2.ZERO
	var insegue: bool = to.length() < 78 and grace <= 0 and not eyes
	# nei sopralluoghi, quelli di due capitoli prima o più scappano invece di inseguire, e non attaccano
	var scappa: bool = G.fl("visita") > 0 and int(EN.get(e.a.get("id", ""), {}).get("lv", 0)) <= G.fl("cap") - 2
	if insegue and e.sale < 0.05 and e.visto <= 0.0:
		e.visto = 0.8
		Snd.sfx("avviso", 1.5, 0.3)
	e.visto = maxf(0.0, e.visto - dt)
	e.sale = move_toward(e.sale, 1.0 if insegue else 0.0, dt * 4.0)
	e.giu = move_toward(e.giu, 1.0 if eyes else 0.0, dt * 5.0)
	_enemy_spr(e)
	# inseguono più svelti capitolo dopo capitolo: 50 all'inizio, poco meno di 100 alla fine. Ivo cammina a 88 e corre a 132:
	# dai capitoli di mezzo in poi, per scappare bisogna correre.
	if insegue: v = to.normalized() * (50.0 + 7.0 * float(EN.get(e.a.get("id", ""), {}).get("lv", 0))) * (-1.0 if scappa else 1.0)
	else:
		e.wt -= dt
		if e.wt <= 0:
			e.wt = randf_range(0.8, 2.0)
			e.vel = Vector2.from_angle(randf() * TAU) * (0.0 if randf() < 0.4 else 22.0)
			if e.position.distance_to(e.home) > 40: e.vel = (e.home - e.position).normalized() * 26.0
		v = e.vel
	var old = e.position
	for ax in [Vector2(v.x, 0), Vector2(0, v.y)]:
		var p: Vector2 = e.position + ax * dt
		var c = Vector2i((p / T).floor())
		if not tile_solid(c.x, c.y) and k_at(c.x, c.y) <= 2: e.position = p
	if v.x != 0: e.spr.flip_h = v.x < 0
	if grace <= 0 and not frozen and not G.main.busy() and e.position.distance_to(player.position) < 13 and not scappa:
		_encounter(e)

## Uno che era stato svegliato, rivisto in un sopralluogo: guarda Ivo e, quando gli passa vicino, abbassa un po' la testa.
func _quieto(e: Ent, dt: float) -> void:
	e.bob += dt * 0.4
	var d := player.position - e.position
	if absf(d.x) > 3.0: e.spr.flip_h = d.x < 0
	e.sale = move_toward(e.sale, 1.0 if d.length() < 34.0 else 0.0, dt * 3.0)
	e.spr.position.y = roundf(sin(e.bob * 3.0) * 0.5) - 1.0 + roundf(e.sale * 2.0)

## (12/12) Una cosa che si muove da sola, solo a occhi chiusi (quando=chiusi, la barca di Mareferma, porta=1: ci si sta sopra)
## o solo a occhi aperti (quando=aperti, i carretti del Mercato delle Ore, urta=1: riportano indietro chi prendono).
## corsa=N / corsay=N: va e torna per N caselle (in orizzontale / in verticale), con una sosta di 0,5 s ai capi. giro=a:b: corre da una colonna all'altra e
## ricomincia (v negativo = verso sinistra). v= velocità in pixel al secondo.
func _moto(e: Ent, dt: float, busy: bool) -> void:
	var va: bool = (eyes if e.a.get("quando", "chiusi") == "chiusi" else not eyes) and not busy and not frozen
	var prima: Vector2 = e.position
	# chi ha i piedi sulla barca va con lei (anche se un piede è ancora sullo scoglio: poi lo si mette tutto dentro)
	var sopra: bool = e.a.has("porta") and player != null and _piano(e).has_point(player.position + Vector2(0, -2))
	if va:
		if e.a.has("giro"):
			var q: PackedStringArray = String(e.a.giro).split(":")
			var x0: float = float(q[0]) * T
			var x1: float = float(q[1]) * T
			e.position.x += e.vel.x * dt
			if e.vel.x > 0 and e.position.x > x1: e.position.x = x0
			elif e.vel.x < 0 and e.position.x < x0: e.position.x = x1
			# entra ed esce piano dal bordo della strada, invece di comparire di colpo
			var bordo := minf(e.position.x - x0, x1 - e.position.x)
			e.spr.modulate.a = clampf(bordo / 24.0, 0.0, 1.0)
		elif e.wt > 0.0: e.wt -= dt
		else:
			var L := Vector2(float(e.a.get("corsa", "0")), float(e.a.get("corsay", "0"))) * T
			var dir: float = 1.0 if e.vel.y >= 0.0 else -1.0
			e.frame = clampf(e.frame + dir * e.vel.x * dt / maxf(1.0, L.length()), 0.0, 1.0)
			if e.frame >= 1.0 or e.frame <= 0.0:
				e.vel.y = -1.0 if e.frame >= 1.0 else 1.0
				e.wt = 0.5
				Snd.sfx("passo_legno", 0.6, 0.35)   # la barca tocca lo scoglio
			e.position = e.home + L * e.frame
		e.bob += dt
	if e.a.has("porta"):
		var d: Vector2 = e.position - prima
		if d != Vector2.ZERO and sopra:
			var pz := _piano(e)
			player.position = Vector2(clampf(player.position.x + d.x, pz.position.x + 5.0, pz.end.x - 5.0), player.position.y + d.y)
		e.spr.position.y = roundf(sin(e.bob * 2.0) * 0.6) if va else 0.0
	if e.a.has("urta") and not eyes and not frozen and urto_cd <= 0.0 and player and not busy:
		var fw := float(e.a.get("w", "2"))
		var r := Rect2(e.position.x - fw * 8.0 + 3.0, e.position.y - 7.0, fw * 16.0 - 6.0, 8.0)
		if r.intersects(Rect2(player.position.x - 5, player.position.y - 5, 10, 6)): _urtato()

## Il pavimento di una barca, adesso.
func _piano(e: Ent) -> Rect2:
	var fw := float(e.a.get("w", "1"))
	return Rect2(e.position.x - fw * 8.0, e.position.y - 2.0, fw * 16.0, 16.0)

func _galleggia(q: Rect2) -> bool:
	for z in zattere:
		if is_instance_valid(z) and _piano(z).grow(0.5).encloses(q): return true
	return false

## Per le prove: le caselle d'acqua dove una barca passa (da lì si arriva all'altra riva).
func binario(x: int, y: int) -> bool:
	for z in zattere:
		var fw := int(z.a.get("w", "1"))
		var c0: Vector2i = z.cell
		var c1: Vector2i = z.cell + Vector2i(int(z.a.get("corsa", "0")), int(z.a.get("corsay", "0")))
		if y >= mini(c0.y, c1.y) and y <= maxi(c0.y, c1.y) and x >= mini(c0.x, c1.x) and x <= maxi(c0.x, c1.x) + fw - 1: return true
	return false

func _in_strada(p: Vector2) -> bool:
	for c in carretti:
		if not is_instance_valid(c): continue
		var y: float = c.cell.y * T
		if p.y > y - 1.0 and p.y - 6.0 < y + T + 1.0: return true
	return false

func _urtato() -> void:
	frozen = true
	Snd.sfx("botto", 1.0, 0.55)
	shake = 1.0
	var qui := id
	var tw := create_tween()
	tw.tween_property(player, "position", fuori, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.24).timeout   # non tw.finished: se nel frattempo si cambia mappa, quella non arriva più
	if player == null or id != qui: return
	frozen = false
	urto_cd = 0.6   # un attimo per rialzarsi (non grace: quella è dei nemici)
	if not G.fl("_hc"):   # la prima volta Ivo dice una cosa
		G.f["_hc"] = 1
		G.main.dlg.run("mer_carretto")

## Archivio: chi conta. A occhi aperti sta fermo e guarda Ivo; a occhi chiusi gli viene incontro (attraverso i muri:
## è un sogno) e si sentono i passi. Se lo prende, Ivo ricomincia da dove è entrato.
func _stella(e: Ent, dt: float, busy: bool) -> void:
	if busy or frozen or player == null: return
	var to := player.position - e.position
	e.dirn = _dirname(to)
	e.moving = eyes
	if eyes:
		e.position += to.normalized() * minf(float(e.a.get("v", "44")) * dt, to.length())
		var f0 := int(e.frame)
		e.frame += dt * 7.0
		if int(e.frame) != f0 and int(e.frame) % 2 == 1:
			Snd.sfx("passo_duro", 1.35, clampf(0.5 - to.length() / 400.0, 0.08, 0.5))
	e.upd()
	if to.length() < 9.0 and urto_cd <= 0.0: _preso(e)

func _preso(e: Ent) -> void:
	frozen = true
	Snd.sfx("glitch", 1.0, 0.6)
	await G.main.eye(false, 0.25)
	if player == null or not is_instance_valid(e): return
	player.position = ingresso
	safe = ingresso
	e.position = e.home
	e.frame = 0.0
	await G.main.eye(true, 0.3)
	frozen = false
	urto_cd = 1.0
	if not G.fl("_hs"):
		G.f["_hs"] = 1
		G.main.dlg.run("arc_preso")

## Il nemico nella sua ombra: si alza quando insegue; a occhi chiusi di Ivo sprofonda a metà (si vede solo la parte alta) e sbiadisce.
func _enemy_spr(e: Ent) -> void:
	var s: Vector2 = e.spr.texture.get_size()
	var taglio := roundf(e.giu * s.y * 0.4)
	e.spr.region_enabled = true
	e.spr.region_rect = Rect2(0, 0, s.x, s.y - taglio)
	e.spr.offset = Vector2(0, -(s.y - taglio) / 2.0)
	e.spr.position.y = roundf(sin(e.bob * 3.0) * (1.0 - e.giu)) - 1.0 - roundf(e.sale * 4.0)
	e.spr.modulate.a = lerpf(1.0, 0.75, e.giu)
	e.queue_redraw()

func _encounter(e: Ent) -> void:
	frozen = true
	var key = "k_%s_%s" % [id, e.id]
	var d = e.a
	if d.has("dlg"): await G.main.dlg.run(d.dlg)
	var r: String = await G.main.fight(d.id)
	if r == "dead": return
	G.f[key] = 2 if r == "kill" else 1
	frozen = false
	if is_instance_valid(e):
		ents.erase(e)
		e.queue_free()
	if d.has("after"): G.main.dlg.run(d.after)

# ------------------------------------------------------------ comandi di scena
func get_ent(n: String) -> Ent:
	if n == "ivo": return player
	for e in ents:
		if e.id == n: return e
	return null

func face(n: String, d: String) -> void:
	var e = get_ent(n)
	if e:
		e.dirn = d
		e.upd()

func walk(n: String, dx: int, dy: int) -> void:
	var e = get_ent(n)
	if e == null: return
	var dst = e.position + Vector2(dx, dy) * T
	if G.main.auto:
		e.position = dst
		return
	e.a["_walk"] = "1"
	e.dirn = _dirname(Vector2(dx, dy))
	while is_instance_valid(e) and e.position.distance_to(dst) > 1.5:
		var dt := get_process_delta_time()
		e.moving = true
		e.frame += 7.8 * dt
		e.position = e.position.move_toward(dst, 72.0 * dt)
		e.upd()
		await get_tree().process_frame
	if is_instance_valid(e):
		e.moving = false
		e.a.erase("_walk")
		e.upd()

func emote(n: String, c: String) -> void:
	emo = {"e": n, "c": c, "t": 0.9}
	Snd.sfx("avviso", 1.2, 0.6)
	if not G.main.auto: await get_tree().create_timer(0.8).timeout

## La telecamera parte dalla posizione di Ivo arrotondata come la arrotonda il disegno (snap al pixel): così Ivo resta fermo
## al centro mentre cammina, senza tremare di un pixel. Guarda un po' avanti dove si va (avanti), a pixel interi.
const AVANTI := Vector2(22, 12)
func _camera(dt: float) -> void:
	var dove := Vector2.ZERO
	if player.moving and not frozen: dove = {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[player.dirn] * AVANTI
	if dt >= 1.0: avanti = dove
	else: avanti = avanti.lerp(dove, 1.0 - exp(-dt * (2.6 if player.moving else 1.8)))
	if dove == Vector2.ZERO and avanti.length() < 0.6: avanti = Vector2.ZERO   # l'ultimo mezzo pixel non si trascina
	var p = player.position.round() + avanti.round() - Vector2(240, 143 + int(H.get("camup", "0")))
	if W * T <= 480: p.x = (W * T - 480) / 2.0
	else: p.x = clampf(p.x, 0, W * T - 480)
	if R * T <= 270: p.y = (R * T - 270) / 2.0
	else: p.y = clampf(p.y, 0, R * T - 270)
	cam = p.floor()
	var s = Vector2.ZERO
	if shake > 0 and G.cfg.shake: s = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	position = (-cam + s).floor()

func light(m: ShaderMaterial) -> void:
	var dark = float(H.get("dark", "0"))
	m.set_shader_parameter("tinta", Color(H.get("light", "ffffff")))
	m.set_shader_parameter("buio", dark)
	m.set_shader_parameter("chiusi", lerpf(0.0, 1.0, 1.0 if eyes else 0.0))
	var pts = PackedVector2Array()
	var rad = PackedFloat32Array()
	if player and player.visible:   # nascosto (la bambina che va a letto): niente luce dove stava in piedi
		pts.append(player.position + position - Vector2(0, 10))
		rad.append(92.0)
	for g in glows:
		if pts.size() >= 10: break
		if not is_instance_valid(g): continue
		var q: Vector2 = g.global_position
		if Rect2(-60, -60, 600, 390).has_point(q):
			pts.append(q)
			rad.append(52.0 * g.scale.x)
	m.set_shader_parameter("n_luci", pts.size())
	while pts.size() < 10:
		pts.append(Vector2(-999, -999))
		rad.append(1.0)
	m.set_shader_parameter("luci", pts)
	m.set_shader_parameter("raggi", rad)

## Un tasto disegnato, che respira (o premuto).
static func tasto(ci: CanvasItem, p: Vector2, s: String, giu := false) -> void:
	var b := absf(sin(Time.get_ticks_msec() * 0.004)) * 3.0 if not giu else 0.0
	var o := (p + Vector2(0, -b)).floor()
	var m := maxf(8.0, ceilf(Txt.width(s) / 2.0) + 4.0)   # largo quanto il nome del tasto (i tasti si possono cambiare)
	ci.draw_rect(Rect2(o - Vector2(m + 1, 8), Vector2(m * 2 + 2, 19)), Color(0.05, 0.04, 0.1, 0.9))
	ci.draw_rect(Rect2(o - Vector2(m, 7 if not giu else 5), Vector2(m * 2, 15)), Color("f5f2ea") if not giu else Color("b8acff"))
	ci.draw_rect(Rect2(o + Vector2(-m, 8), Vector2(m * 2, 2)), Color("a8a4bc"))
	Txt.center(ci, o + Vector2(1, -6 if not giu else -4), s, Color("1a1622"))

# ------------------------------------------------------------ particelle e interfaccia
func _fx_init() -> void:
	parts = []
	var n: int = {"pioggia": 90, "polvere": 26, "neve": 40, "cenere": 30, "cifre": 24, "petali": 22, "stelle": 40}.get(H.get("fx", ""), 0)
	for i in n: parts.append([Vector2(randf() * 480, randf() * 270), randf()])

func _fx(dt: float) -> void:
	if H.has("tempo") and eyes: return   # tempo=1 (Mercato delle Ore): a occhi chiusi si ferma anche la cenere
	for p in parts:
		var t: float = p[1]
		match H.fx:
			"pioggia": p[0] += Vector2(-60, 300 + t * 120) * dt
			"polvere": p[0] += Vector2(sin(p[0].y * 0.05 + t * 6) * 6, -3 - t * 5) * dt
			"neve": p[0] += Vector2(sin(p[0].y * 0.04 + t * 6) * 9, 10 + t * 14) * dt
			"cenere": p[0] += Vector2(6 + sin(p[0].y * 0.05) * 8, 9 + t * 12) * dt
			"cifre": p[0] += Vector2(0, 24 + t * 30) * dt
			"petali": p[0] += Vector2(-14 - t * 10 + sin(p[0].y * 0.06) * 10, 14 + t * 8) * dt
			"stelle": p[0] += Vector2(0, -4 - t * 8) * dt
		p[0] = Vector2(fposmod(p[0].x, 480), fposmod(p[0].y, 270))

func _draw_over() -> void:
	if id == "" or G.main.mode != "world": return
	# nebbia=1: bianco tutto attorno, si vede solo vicino a Ivo; a occhi chiusi si dirada (sotto scritte e barra)
	if nebbia_v > 0.01 and player and player.visible:
		var nc := (player.position + position + Vector2(0, -8)).floor()
		var col := Color(0.92, 0.93, 0.95, nebbia_v)
		var nr := 64.0
		over.draw_texture_rect(nebbia_tex, Rect2(nc - Vector2(nr, nr), Vector2(nr, nr) * 2.0), false, col)
		over.draw_rect(Rect2(0, 0, 480, maxf(0.0, nc.y - nr)), col)
		over.draw_rect(Rect2(0, nc.y + nr, 480, maxf(0.0, 270.0 - nc.y - nr)), col)
		over.draw_rect(Rect2(0, nc.y - nr, maxf(0.0, nc.x - nr), nr * 2.0), col)
		over.draw_rect(Rect2(nc.x + nr, nc.y - nr, maxf(0.0, 480.0 - nc.x - nr), nr * 2.0), col)
	for p in parts:
		var t: float = p[1]
		match H.fx:
			"pioggia": over.draw_line(p[0], p[0] + Vector2(-2, 9), Color(0.6, 0.7, 0.9, 0.25 + t * 0.2))
			"cifre": Txt.draw(over, p[0].floor(), str(int(t * 10 + Time.get_ticks_msec() * 0.002) % 10), Color(0.6, 0.5, 1, 0.25))
			"petali": over.draw_rect(Rect2(p[0].floor(), Vector2(2, 1)), Color(1, 0.75, 0.8, 0.7))
			"stelle": over.draw_rect(Rect2(p[0].floor(), Vector2.ONE * (1 + int(t * 2))), Color(0.8, 0.75, 1, 0.3 + 0.4 * absf(sin(t * 20 + Time.get_ticks_msec() * 0.002))))
			_: over.draw_rect(Rect2(p[0].floor(), Vector2.ONE), Color(1, 1, 1, 0.2 + t * 0.35))
	if not emo.is_empty():
		emo.t -= get_process_delta_time()
		var e = get_ent(emo.e)
		if e: Txt.shadow(over, (e.position + position + Vector2(-3, -40 - maxf(0, emo.t - 0.7) * 20)).floor(), emo.c, Color("ffb45c"), 1)
		if emo.t <= 0: emo = {}
	if player and G.fl("sa_occhi") and not G.fl("_hb") and not G.main.dlg.active:
		var pc := Vector2i((player.position / T).floor())
		var vicino := false
		for yy in range(-2, 3): for xx in range(-2, 3): if k_at(pc.x + xx, pc.y + yy) in [5, 6]: vicino = true
		if vicino:
			tasto(over, player.position + position + Vector2(0, -44), G.tasto("occhi"), eyes)
			if eyes and eye_t < EYE_MAX - 0.8: G.f["_hb"] = 1
	if name_t > 0 and H.has("title"):
		var a = minf(1.0, minf(name_t, 3.0 - name_t) * 2.0)
		over.draw_rect(Rect2(0, 8, 24 + Txt.width(H.title), 20), Color(0.03, 0.02, 0.06, a * 0.6))
		Txt.shadow(over, Vector2(14, 12), G.t(H.title), Color(1, 1, 1, a))
		over.draw_line(Vector2(14, 26), Vector2(14 + 120 * a, 26), Color(1, 0.7, 0.36, a * 0.8))
	# nell'ultimo secondo a occhi chiusi la barra si accende e si spegne: a occhi chiusi tutto è viola, un cambio di colore non si vedrebbe
	var spenta: bool = eyes and eye_t < 1.0 and int(Time.get_ticks_msec() / 110) % 2 == 1
	if eye_t < EYE_MAX - 0.02 and player and not spenta:
		var p = (player.position + position + Vector2(-12, -32)).floor()
		over.draw_rect(Rect2(p, Vector2(24, 3)), Color(0, 0, 0, 0.7))
		var bc := Color("b8acff") if eye_lock <= 0 else Color("c8404f")
		if eyes and eye_t < 1.0:
			bc = Color.WHITE
			over.draw_rect(Rect2(p - Vector2(1, 1), Vector2(26, 5)), Color(1, 1, 1, 0.35))
		over.draw_rect(Rect2(p + Vector2(1, 1), Vector2(22.0 * maxf(0.0, eye_t) / EYE_MAX, 1)), bc)
