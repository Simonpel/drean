extends Node
## Video verticali per i social (solo build di debug): 1080×1920, senza ffmpeg. Due passate, tutte e due con finestra:
##  1) gira:   Godot --path . --fixed-fps 30 --write-movie <cartella>\<nome>.png -- --debug=clip:<nome>
##     il gioco vero ripreso dal Movie Maker a 480×270 (PNG + WAV); scritte e tempi vanno in <cartella>\<nome>.json
##  2) monta:  Godot --path . -- --debug=verticale:<nome>:<cartella>:<file.avi>      (nei percorsi | al posto di :)
##     il gioco ingrandito 2 volte al centro, la scritta sopra, DREAN sotto, cartolina finale; AVI MJPEG con l'audio
## Tutto in una volta: tools\clip.ps1 <nome>.   Clip: spot, occhi, stacco, cartello.   Vedi CONTESTO.md §6c.

const FPS := 30
const CARTOLINA := 2.6          # secondi della cartolina finale
const GR := Rect2(60, 560, 960, 540)   # dove sta il gioco nel video verticale (480×270 ingrandito 2 volte)
const DIRS := [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(0.71, 0.71), Vector2(-0.71, 0.71), Vector2(0.71, -0.71), Vector2(-0.71, -0.71)]
var arg := ""
var M
var W
var t := 0.0
var _st := {}
var caps: Array = []   # [fotogramma, testo]
var f0 := 0            # fotogramma da cui parte il video (prima c'è l'avvio del gioco)
var card := -1
var bot := false       # lo scontro lo gioca il bot dei test, in tempo reale
var zitto := false     # niente nome del posto (lo spot lo farebbe comparire sulla casa)

func _ready() -> void:
	M = G.main
	W = M.world
	var p := arg.split(":")
	if p[0] == "clip": gira.call_deferred(p[1])
	elif p[0] == "sticker": sticker(p[1].replace("|", ":"))
	else: monta.call_deferred(p[1], p[2].replace("|", ":"), p[3].replace("|", ":"))

## Sticker per i video (CapCut ecc.): personaggi e nemici dei primi capitoli ingranditi 8 volte, pixel netti, sfondo trasparente.
## Niente di quello che si scopre dopo (Brace, Quiete, Norden, il Sonno, le guardie).   --debug=sticker:<cartella>
func sticker(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var n := 0
	for c in ["ivo", "andrea", "papa", "clara", "olmo", "bruna", "pim", "zeno", "gregorio", "milo"]:
		var p := ProjectSettings.globalize_path("res://assets/chars/%s.png" % c)
		if not FileAccess.file_exists(p): continue
		n += _ingrandisci(Image.load_from_file(p).get_region(Rect2i(0, 0, 16, 24)), cartella.path_join("personaggio_%s.png" % c))
	for e in ["modulo", "nonna", "vicino", "palla", "clara", "bagnante", "gabbiano", "onda", "bagnino", "guardamare", "strillone", "esattore", "dado", "ricordo", "banco", "denti", "appendino", "corridoio", "ritardo", "prof"]:
		var p := ProjectSettings.globalize_path("res://assets/enemies/%s.png" % e)
		if not FileAccess.file_exists(p): continue
		n += _ingrandisci(Image.load_from_file(p), cartella.path_join("nemico_%s.png" % e))
	print("sticker: ", n, " in ", cartella)
	get_tree().quit()

func _ingrandisci(img: Image, path: String) -> int:
	img.convert(Image.FORMAT_RGBA8)
	img.resize(img.get_width() * 8, img.get_height() * 8, Image.INTERPOLATE_NEAREST)
	return 1 if img.save_png(path) == OK else 0

func _process(dt: float) -> void:
	t += dt
	if zitto: W.name_t = 0.0
	if bot: _bot(dt)

# ================================================================ 1) gira
func gira(nome: String) -> void:
	M.menu.close()
	match nome:
		"spot": await _spot()
		"occhi": await _occhi()
		"stacco": await _stacco()
		"cartello": await _cartello()
		_:
			print("ERRORE: clip sconosciuta ", nome)
			get_tree().quit()
			return
	card = Engine.get_process_frames()
	await fino(t + CARTOLINA)
	var mp := Engine.get_write_movie_path()
	if mp != "":
		var f := FileAccess.open(mp.get_basename() + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"f0": f0, "caps": caps, "card": card, "zoom": zooms}))
		f.close()
	print("clip ", nome, ": ", Engine.get_process_frames() - f0, " fotogrammi")
	get_tree().quit()

## Il video comincia da qui.
func via() -> void:
	t = 0.0
	f0 = Engine.get_process_frames()

func scritta(s: String) -> void:
	caps.append([Engine.get_process_frames(), s])

## Quanto è ingrandito il gioco nel video da qui in poi: z 2 = tutto lo schermo, z 3 = un pezzo 320×180 da (x, y).
var zooms: Array = []
func inquadra(z: int, x := 0.0, y := 0.0) -> void:
	zooms.append([Engine.get_process_frames(), z, x, y])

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

func tocca(a: String) -> void:
	premi(a, true)
	for i in 3: await get_tree().process_frame
	premi(a, false)

func lascia() -> void:
	for a in _st.keys(): premi(a, false)

## Una mappa pronta da riprendere: niente nome del posto, niente cartelli che partono da soli, niente agguati.
func mappa(id: String, segno: String, cap: int, flag := {}) -> void:
	lascia()
	G.new_game()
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

func entrata(id: String) -> String:
	var dd: Dictionary = W.read_maps()[id].defs
	for k in dd: if dd[k].type in ["door", "spawn", "save"]: return k
	return dd.keys()[0]

## Uno scontro già nella fase delle schivate. La vita non cala: i colpi che passano non si vedono (vedi _bot).
func scontro(id: String, pat: String, bolla := "", lv := 1.0) -> void:
	lascia()
	var B = M.battle
	B.E = load("res://data/enemies.gd").DATA[id]
	B.eid = id
	B._setup()
	B.lv = lv
	M.mode = "battle"
	B.visible = true
	B._begin(pat)
	B.bubble = bolla
	B.tut_sc = 0.0     # lo scontro non si muove da solo: lo fa andare _bot, un fotogramma alla volta
	B.state = "dodge"
	B.open_amt = 1.0
	Snd.music(B.E.get("music", "scontro"), 0.01)

func _bot(dt: float) -> void:
	var B = M.battle
	if B.state != "dodge" or B.open_amt < 1.0: return
	_pensa(B)
	# chiude gli occhi quando un colpo sta per toccare l'iride, come chi ha capito il gioco
	var vicino := false
	for q in B.pup:
		for b in B.B:
			if b.life <= 0 or (b.has("wait") and b.t < b.wait): continue
			var w: float = Txt.width(b.s) * 0.5 if b.k == "w" else b.r
			if q.distance_to(b.p) - w - B.PR < 5.0: vicino = true
	B.bot_blink = vicino and B.bl <= 0.0 and B.bl_cd <= 0.0
	B._dodge(dt, true)
	B.inv = 0.05   # sotto 1/14 l'iride non lampeggia, e lo scontro non conta colpi
	B.hurt = 0.0

## Lo stesso bot dei test (debug.gd, _think): sceglie la direzione con meno colpi addosso.
func _pensa(B) -> void:
	var best := -1e9
	var bd := Vector2.ZERO
	for d in DIRS:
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
					var bp: Vector2 = b.p + (b.v * st if not b.has("orb") else Vector2.ZERO)
					var w: float = 16.0 if b.k == "w" else b.r
					var ds: float = q.distance_to(bp) - w - 4
					if ds < 16: sc -= (16 - ds) * (3.0 if ds < 2 else 1.0)
				for l in B.LZ:
					if absf((q - l.p).dot(Vector2(-l.d.y, l.d.x))) - l.w * 0.5 - 4 < 6: sc -= 40
				sc -= q.distance_to(c) * 0.03
		if sc > best:
			best = sc
			bd = d
	B.bot_dir = bd

# ---------------------------------------------------------------- le clip
## Lo spot delle Andrelline, intero, fino alla TV di casa di Ivo.
func _spot() -> void:
	mappa("cli_stanza", "S", 0, {"stato": 0, "_ivo_letto": 1})
	via()
	scritta("Nel mio gioco c'è questa pubblicità.")
	M.spot.play("casa", "Y", true)
	await fino(27.9)
	zitto = true
	await fino(32.0)

## Un muro che non si scansa, gli occhi che si chiudono, poi i colpi veri del Guardamare.
func _occhi() -> void:
	var B = M.battle
	scontro("guardamare", "vuoto:dur=9999", "", 0.6)
	B.open_amt = 0.0
	via()
	Snd.sfx("apri")
	create_tween().tween_property(B, "open_amt", 1.0, 0.3)
	scritta("Questo muro non si può schivare.")
	bot = true
	await fino(0.6)
	B._muro(B._lato())
	while B.bl <= 0.0: await get_tree().process_frame
	scritta("Però puoi chiudere gli occhi.")
	for i in 2:
		while not B.B.is_empty() and B._dist() > -20.0: await get_tree().process_frame
		await fino(t + 0.5)
		B._muro(B._lato())
	while not B.B.is_empty() and B._dist() > -20.0: await get_tree().process_frame
	await fino(t + 0.3)
	var q: Array = B.pup.duplicate()
	B._begin("walls:rate=1.1,sp=90,gap=19")
	B.pup = q
	B.bubble = "IDENTIFICARSI."
	await fino(t + 6.5)

## Sotto la pioggia, tranquilli; poi di colpo lo scontro con Clara.
func _stacco() -> void:
	mappa("strada", entrata("strada"), 1)
	via()
	scritta("Un gioco tranquillo, in pixel art, sotto la pioggia.")
	premi("dx", true)
	await fino(4.2)
	var B = M.battle
	scontro("clara", "spiral:rate=.16,sp=70,arms=3", "Era buono?", 1.0)
	for i in 45: B._dodge(1.0 / 60.0, true)   # i colpi sono già in volo quando si stacca
	B.inv = 0.05
	M.glitch = 1.0
	Snd.sfx("avviso")
	scritta("...più o meno.")
	bot = true
	await fino(11.0)

## «NON SPORGERSI», riletto: «SPORGERSI». Poi a occhi chiusi giù dal bordo, sul ponte che non si vede.
func _cartello() -> void:
	mappa("dom_retro", "V", 1, {"dom_fatto": 1, "dis_1": 1})
	W.player.dirn = "up"
	W.player.upd()
	via()
	scritta("Leggi sempre i cartelli due volte.")
	await fino(1.0)
	await tocca("ok")
	inquadra(3, 0, 90)   # da vicino: il cartello, Ivo e la scritta nel riquadro, leggibili sul telefono
	await fino(2.8)
	await tocca("ok")
	await fino(3.6)
	await tocca("ok")
	await fino(5.4)
	await tocca("ok")
	await fino(5.7)
	inquadra(2)
	await fino(5.9)
	premi("occhi", true)
	await fino(6.2)
	premi("giu", true)
	# si ferma a metà del ponte, sopra il vuoto: le palpebre reggono poco più di due secondi, poi si riaprono e si cade
	while W.player.position.y < 11 * 16 + 11 and t < 8.0: await get_tree().process_frame
	premi("giu", false)
	await fino(t + 0.6)

# ================================================================ 2) monta
var cur: Texture2D
var now_f := 0
var meta := {}
var tela: Node2D

func monta(nome: String, cartella: String, uscita: String) -> void:
	var files: Array = []
	for f in DirAccess.get_files_at(cartella):
		if f.begins_with(nome) and f.ends_with(".png"): files.append(f)
	files.sort()
	meta = JSON.parse_string(FileAccess.get_file_as_string(cartella.path_join(nome + ".json")))
	var au := _wav(cartella.path_join(nome + ".wav"))
	var da := int(meta.f0)
	var n := files.size() - da
	if n <= 0:
		print("ERRORE: nessun fotogramma in ", cartella)
		get_tree().quit()
		return
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 1920)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	tela = Node2D.new()
	tela.draw.connect(_tela)
	sv.add_child(tela)
	var avi := Avi.new()
	avi.apri(uscita, 1080, 1920, FPS, n, au.rate, au.ch)
	var blocco: int = au.ch * 2
	for i in n:
		cur = ImageTexture.create_from_image(Image.load_from_file(cartella.path_join(files[da + i])))
		now_f = da + i
		tela.queue_redraw()
		await RenderingServer.frame_post_draw
		avi.video(sv.get_texture().get_image().save_jpg_to_buffer(0.86))
		var a0: int = int(round(float(da + i) * au.rate / FPS)) * blocco
		var a1: int = int(round(float(da + i + 1) * au.rate / FPS)) * blocco
		var pezzo: PackedByteArray = au.data.slice(mini(a0, au.data.size()), mini(a1, au.data.size()))
		if pezzo.size() < a1 - a0:
			var z := PackedByteArray()
			z.resize(a1 - a0 - pezzo.size())
			pezzo.append_array(z)
		avi.audio(pezzo)
		if i % 150 == 0: print("  %d / %d" % [i, n])
	avi.chiudi()
	print("scritto ", uscita, " (", n, " fotogrammi, ", "%.1f" % (float(n) / FPS), " s)")
	get_tree().quit()

func _tela() -> void:
	var c := tela
	c.draw_rect(Rect2(0, 0, 1080, 1920), Color("0a0814"))
	c.draw_rect(GR.grow(3), Color("2a2440"))
	var src := Rect2(0, 0, 480, 270)
	for zm in meta.get("zoom", []):
		if int(zm[0]) <= now_f: src = Rect2(float(zm[2]), float(zm[3]), 960.0 / float(zm[1]), 540.0 / float(zm[1]))
	c.draw_texture_rect_region(cur, GR, src)
	var a := 0.0   # cartolina finale
	if int(meta.card) >= 0: a = clampf(float(now_f - int(meta.card)) / (0.4 * FPS), 0.0, 1.0)
	var testo := ""
	var dal := 0
	for cp in meta.caps:
		if int(cp[0]) <= now_f:
			testo = cp[1]
			dal = int(cp[0])
	if testo != "":
		var k := clampf(float(now_f - dal) / (0.15 * FPS), 0.0, 1.0) * (1.0 - a)
		var ls := Txt.wrap(testo, 160)
		var y0 := 420.0 - ls.size() * 78 / 2.0 + (1.0 - k) * 14.0
		for i in ls.size():
			var x := 540.0 - Txt.width(ls[i]) * 3.0
			Txt.draw(c, Vector2(x + 6, y0 + i * 78 + 6), ls[i], Color(0, 0, 0, 0.85 * k), -1, 6)
			Txt.draw(c, Vector2(x, y0 + i * 78), ls[i], Color(0.96, 0.95, 0.92, k), -1, 6)
	var b := 1.0 - a
	Txt.draw(c, Vector2(62, 1112), "EARLY FOOTAGE", Color(1, 1, 1, 0.4 * b), -1, 2)
	_logo(c, Vector2(540, 1180), 6, b)
	if a > 0.0:
		c.draw_rect(Rect2(0, 0, 1080, 1920), Color(0.012, 0.01, 0.025, a))
		_logo(c, Vector2(540, 760), 12, a)
		c.draw_line(Vector2(540 - 220 * a, 952), Vector2(540 + 220 * a, 952), Color(1, 0.7, 0.36, 0.8 * a), 3.0)
		Txt.center(c, Vector2(540, 984), "un gioco di Simone Pellegrini", Color(0.66, 0.64, 0.74, a), 4)
		Txt.center(c, Vector2(540, 1080), "in sviluppo", Color(1, 0.7, 0.36, a), 3)

func _logo(c: CanvasItem, p: Vector2, sc: int, a: float) -> void:
	var o := maxf(2.0, sc / 2.5)
	Txt.center(c, p + Vector2(o, o), "DREAN", Color(0.3, 0.25, 0.6, a), sc)
	Txt.center(c, p, "DREAN", Color(1, 1, 1, a), sc)

## Il WAV del Movie Maker, portato a PCM 16 bit.
func _wav(path: String) -> Dictionary:
	var by := FileAccess.get_file_as_bytes(path)
	var p := 12
	var fmt := {"tag": 1, "ch": 2, "rate": 44100, "bits": 16}
	var data := PackedByteArray()
	while p + 8 <= by.size():
		var id := by.slice(p, p + 4).get_string_from_ascii()
		var sz := by.decode_u32(p + 4)
		if id == "fmt ": fmt = {"tag": by.decode_u16(p + 8), "ch": by.decode_u16(p + 10), "rate": by.decode_u32(p + 12), "bits": by.decode_u16(p + 22)}
		elif id == "data":
			if sz == 0 or p + 8 + sz > by.size(): sz = by.size() - p - 8
			data = by.slice(p + 8, p + 8 + sz)
		p += 8 + sz + (sz & 1)
	print("audio: formato %d, %d canali, %d Hz, %d bit" % [fmt.tag, fmt.ch, fmt.rate, fmt.bits])
	if fmt.bits == 16 and fmt.tag != 3: return {"rate": fmt.rate, "ch": fmt.ch, "data": data}
	var nb: int = fmt.bits / 8
	var n: int = data.size() / nb
	var out := PackedByteArray()
	out.resize(n * 2)
	for i in n:
		var v := 0.0
		if fmt.tag == 3: v = data.decode_float(i * 4)
		elif nb == 4: v = data.decode_s32(i * 4) / 2147483648.0
		elif nb == 3:
			var x: int = data[i * 3] | (data[i * 3 + 1] << 8) | (data[i * 3 + 2] << 16)
			if x >= 0x800000: x -= 0x1000000
			v = x / 8388608.0
		out.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return {"rate": fmt.rate, "ch": fmt.ch, "data": out}

## AVI con video MJPEG e audio PCM 16 bit, lo stesso formato del Movie Maker di Godot (si apre con i lettori di Windows).
class Avi:
	var fa: FileAccess
	var movi := 0
	var idx := PackedByteArray()
	var n := 0

	func cc(s: String) -> void:
		fa.store_buffer(s.to_ascii_buffer())

	func lista(tipo: String) -> int:
		cc("LIST")
		var p := fa.get_position()
		fa.store_32(0)
		cc(tipo)
		return p

	func chiudi_lista(p: int) -> void:
		var fine := fa.get_position()
		fa.seek(p)
		fa.store_32(fine - p - 4)
		fa.seek(fine)

	func apri(path: String, w: int, h: int, fps: int, frames: int, rate: int, ch: int) -> void:
		fa = FileAccess.open(path, FileAccess.WRITE)
		cc("RIFF")
		fa.store_32(0)
		cc("AVI ")
		var hdrl := lista("hdrl")
		cc("avih")
		fa.store_32(56)
		for v in [1000000 / fps, 0, 0, 0x10, frames, 0, 2, 1 << 20, w, h, 0, 0, 0, 0]: fa.store_32(v)
		var sv := lista("strl")
		cc("strh")
		fa.store_32(56)
		cc("vids")
		cc("MJPG")
		for v in [0, 0, 0, 1, fps, 0, frames, 1 << 20, 0xFFFFFFFF, 0]: fa.store_32(v)
		for v in [0, 0, w, h]: fa.store_16(v)
		cc("strf")
		fa.store_32(40)
		for v in [40, w, h]: fa.store_32(v)
		fa.store_16(1)
		fa.store_16(24)
		cc("MJPG")
		for v in [w * h * 3, 0, 0, 0, 0]: fa.store_32(v)
		chiudi_lista(sv)
		var sa := lista("strl")
		cc("strh")
		fa.store_32(56)
		cc("auds")
		var ba := ch * 2
		for v in [0, 0, 0, ba, rate * ba, 0, int(round(float(frames) * rate / fps)), 1 << 16, 0xFFFFFFFF, ba]: fa.store_32(v)
		for v in [0, 0, 0, 0]: fa.store_16(v)
		cc("strf")
		fa.store_32(18)
		fa.store_16(1)
		fa.store_16(ch)
		fa.store_32(rate)
		fa.store_32(rate * ba)
		fa.store_16(ba)
		fa.store_16(16)
		fa.store_16(0)
		chiudi_lista(sa)
		chiudi_lista(hdrl)
		movi = lista("movi")

	func pezzo(id: String, b: PackedByteArray) -> void:
		var off := fa.get_position() - (movi + 4)
		cc(id)
		fa.store_32(b.size())
		fa.store_buffer(b)
		if b.size() % 2 == 1: fa.store_8(0)
		var e := PackedByteArray()
		e.resize(16)
		e.encode_u32(0, id.to_ascii_buffer().decode_u32(0))
		e.encode_u32(4, 0x10)
		e.encode_u32(8, off)
		e.encode_u32(12, b.size())
		idx.append_array(e)

	func video(jpg: PackedByteArray) -> void:
		pezzo("00dc", jpg)
		n += 1

	func audio(pcm: PackedByteArray) -> void:
		pezzo("01wb", pcm)

	func chiudi() -> void:
		chiudi_lista(movi)
		cc("idx1")
		fa.store_32(idx.size())
		fa.store_buffer(idx)
		var fine := fa.get_position()
		fa.seek(4)
		fa.store_32(fine - 8)
		fa.close()
