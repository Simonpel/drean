extends Node2D
## La discesa nei sogni (e la risalita): il "caricamento" tra la Veglia e un Distretto.
## Comandi negli script:  sogno mappa:segno chiave|TITOLO|Sottotitolo      risveglio mappa:segno

# chiave: [fondo, veli, luce, oggetti che passano, parole sussurrate]
const LUOGHI := {
	"prova": ["0a0818", "6a5fd0", "d8d0ff", ["scrivania", "sedia", "cestino", "schedario", "boccione"], ["ancora uno", "firmi qui", "non si appoggi", "respiri", "dieci", "nove"]],
	"domenica": ["1a0c14", "c8704a", "ffe0a8", ["tavolo", "orologiomuro", "fiori", "fornello", "albero", "dondolo", "tv"], ["è pronto", "lavati le mani", "ancora un po'", "chi ha suonato?", "le tre", "lascia la luce", "domani"]],
	"mare": ["04101c", "2f7fa8", "c8f0ff", ["barca", "conchiglia", "ombrellone", "ancora", "rete", "bitta"], ["corto", "lungo", "corto", "ci sei?", "non si tocca", "piano", "da quanto"]],
	"mercato": ["14060c", "a8324a", "ffd060", ["clessidra", "lanterna", "slot", "sacchi", "banco", "tappeti"], ["quanto?", "un'ora", "a chi tocca", "lo tenga", "non faccio resi", "avanti", "mezza"]],
	"archivio": ["06040e", "4d3d78", "c8b8ff", ["libri", "banchino", "candela", "letto", "scala", "pendolo"], ["presente", "non voltarti", "chi c'è?", "sotto", "ancora cinque minuti", "si sente anche tu?", "buonanotte"]],
	"bianco": ["b8c4cc", "e8eef2", "ffffff", ["lettino", "flebo", "panni", "carrello"], ["nome?", "", "come si chiama", "", "faccia con calma", ""]],
	"nucleo": ["03020a", "4a3fa0", "ffd9b0", ["lanterna", "faro", "culla", "orologiomuro", "barca", "fiori", "libri"], ["papà", "solo una notte", "venite", "c'è posto", "è grande", "chi arriva?", "subito"]],
	"su": ["101014", "5a5f70", "e8e4dc", ["velo", "lampada", "letto"], ["dieci", "nove", "otto", "si svegli", "il neon"]],
}
var rect: ColorRect
var mat: ShaderMaterial
var p := 0.0
var alfa := 0.0
var apri := 0.0
var verso := 1.0
var luogo: Array = []
var cose: Array = []
var pulv: Array = []
var voci: Array = []
var tex := {}
var ivo: Texture2D
var titolo := ""
var sotto := ""
var ta := 0.0
var t := 0.0
var vel := 1.0
var note := 0

func _ready() -> void:
	visible = false
	rect = ColorRect.new()
	rect.size = Vector2(480, 270)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.show_behind_parent = true
	mat = ShaderMaterial.new()
	mat.shader = load("res://src/shaders/discesa.gdshader")
	rect.material = mat
	add_child(rect)

func _prepara(k: String, v: float) -> void:
	luogo = LUOGHI[k]
	mat.set_shader_parameter("ca", Color(luogo[0]))
	mat.set_shader_parameter("cb", Color(luogo[1]))
	mat.set_shader_parameter("cc", Color(luogo[2]))
	mat.set_shader_parameter("verso", v)
	verso = v
	p = 0.0
	alfa = 0.0
	apri = 0.0
	ta = 0.0
	t = 0.0
	note = 0
	cose = []
	voci = []
	pulv = []
	for n in luogo[3]:
		if not tex.has(n): tex[n] = load("res://assets/props/%s.png" % n)
	for i in 70: pulv.append([Vector2.from_angle(randf() * TAU) * randf_range(0.1, 1.0), randf(), randf()])
	visible = true

func scendi(map: String, mark: String, k: String, t1: String, t2: String) -> void:
	var M = G.main
	if M.auto:
		M.world.load_map(map, mark)
		return
	titolo = G.t(t1)
	sotto = G.t(t2)
	ivo = load("res://assets/chars/%s.png" % ("ivo2" if k == "nucleo" else G.ivo_spr()))
	Snd.music("silenzio", 1.5)
	Snd.amb("")
	Snd.sfx("discesa", 1.0, 0.9)
	_prepara(k, 1.0)
	var dur := 11.0
	var tw := create_tween()
	tw.tween_property(self, "alfa", 1.0, 1.8)
	while p < 1.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		vel = move_toward(vel, 5.0 if Input.is_action_pressed("ok") and t > 1.5 else 1.0, dt * 6.0)
		p += dt * vel / dur
		if titolo != "": ta = smoothstep(0.52, 0.62, p) * (1.0 - smoothstep(0.86, 0.95, p))
	# si arriva: il mondo si apre dentro l'occhio
	M.world.load_map(map, mark)
	M.lid.set_shader_parameter("aperto", 1.0)
	var tw2 := create_tween()
	tw2.tween_property(self, "apri", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw2.finished
	visible = false
	apri = 0.0

func risali(map: String, mark: String) -> void:
	var M = G.main
	if M.auto:
		M.world.load_map(map, mark)
		return
	titolo = ""
	ivo = load("res://assets/chars/%s.png" % ("ivo2" if map.begins_with("rea") else G.ivo_spr()))
	Snd.music("silenzio", 0.8)
	Snd.amb("")
	Snd.sfx("risalita", 1.0, 0.8)
	# chi è stato appena liberato si sente da solo, una volta (è un pezzo della canzone di Andrea; nessuno lo dice)
	for k in Snd.STRATI:
		if G.fl(Snd.STRATI[k]) and not G.fl("_sh_" + k):
			G.f["_sh_" + k] = 1
			Snd.strato_solo(k)
			break
	_prepara("su", -1.0)
	create_tween().tween_property(self, "alfa", 1.0, 0.7)
	while p < 1.0:
		await get_tree().process_frame
		vel = move_toward(vel, 4.0 if Input.is_action_pressed("ok") and t > 0.8 else 1.0, get_process_delta_time() * 6.0)
		p += get_process_delta_time() * vel / 4.2
	M.world.load_map(map, mark)
	M.lid.set_shader_parameter("aperto", 1.0)
	var tw2 := create_tween()
	tw2.tween_property(self, "apri", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	visible = false
	apri = 0.0

func _process(dt: float) -> void:
	if not visible: return
	t += dt
	mat.set_shader_parameter("p", p)
	mat.set_shader_parameter("alfa", alfa)
	mat.set_shader_parameter("apri", apri)
	# cose che passano, capovolte e lente
	if randf() < dt * 1.5 * vel and cose.size() < 9 and p < 0.9 and t > 1.0:
		cose.append({"n": luogo[3].pick_random(), "a": randf() * TAU, "z": 1.0 if verso > 0 else 0.08, "r": randf() * TAU, "vr": randf_range(-0.7, 0.7), "d": randf_range(0.5, 1.0)})
	for c in cose:
		c.z -= dt * 0.17 * verso * vel
		c.r += c.vr * dt
		c.a += dt * 0.12
	cose = cose.filter(func(c): return c.z > 0.05 and c.z < 1.1)
	for q in pulv:
		q[1] -= dt * (0.16 + q[2] * 0.2) * verso * vel
		if q[1] <= 0.02 or q[1] > 1.0:
			q[1] = 1.0 if verso > 0 else 0.05
			q[0] = Vector2.from_angle(randf() * TAU) * randf_range(0.1, 1.0)
	if randf() < dt * 0.9 and voci.size() < 4 and p > 0.08 and p < 0.85:
		var w: String = luogo[4].pick_random()
		if w != "": voci.append([G.t(w), Vector2(randf_range(50, 400), randf_range(40, 220)), 0.0])
	for v in voci:
		v[2] += dt * 0.42
		v[1] += Vector2(sin(t + v[1].y) * 4, -5 * verso) * dt
	voci = voci.filter(func(v): return v[2] < 1.0)
	queue_redraw()

func _draw() -> void:
	var c0 := Vector2(240 - sin(Time.get_ticks_msec() * 0.00031) * 16, 135 - cos(Time.get_ticks_msec() * 0.00023) * 12)
	var k: float = alfa * (1.0 - apri)
	var luce := Color(luogo[2]) if luogo.size() else Color.WHITE
	for q in pulv:
		var pos: Vector2 = c0 + q[0] * 34.0 / q[1]
		var s: float = clampf(0.5 / q[1], 1, 4)
		draw_rect(Rect2(pos.floor(), Vector2.ONE * roundf(s)), Color(luce, k * clampf((1.0 - q[1]) * 1.2, 0, 1) * (0.3 + 0.7 * q[2])))
	for c in cose:
		var pos: Vector2 = c0 + Vector2.from_angle(c.a) * Vector2(40, 24) * c.d / c.z
		var sc: float = clampf(0.32 / c.z, 0.15, 3.0)
		var tx: Texture2D = tex[c.n]
		var al: float = k * clampf((1.0 - c.z) * 1.6, 0, 1) * clampf((c.z - 0.05) * 6.0, 0, 1) * 0.6
		draw_set_transform(pos, c.r, Vector2.ONE * sc)
		draw_texture(tx, -tx.get_size() / 2, Color(luce.lerp(Color.WHITE, 0.4), al))
	draw_set_transform(Vector2.ZERO)
	# Ivo che cade, piano
	if ivo and p > 0.04:
		var kk := k * smoothstep(0.04, 0.16, p) * (1.0 - smoothstep(0.82, 0.96, p))
		var pos := c0 + Vector2(sin(t * 0.8) * 18, (8 + cos(t * 0.6) * 10) * verso)
		var ang := (PI if verso > 0 else 0.0) + sin(t * 0.5) * 0.6 + p * 1.6 * verso
		var sc := lerpf(2.0, 0.6, p) if verso > 0 else lerpf(0.6, 2.0, p)
		for j in 3:
			draw_set_transform(pos - Vector2(sin(t * 0.8 - j * 0.3) * 3, 9 * (j + 1) * verso) * sc * 0.6, ang - j * 0.12, Vector2.ONE * sc)
			draw_texture_rect_region(ivo, Rect2(-8, -12, 16, 24), Rect2(16, 0, 16, 24), Color(luce, kk * (0.16 - j * 0.04)))
		draw_set_transform(pos, ang, Vector2.ONE * sc)
		draw_texture_rect_region(ivo, Rect2(-8, -12, 16, 24), Rect2(16, 0, 16, 24), Color(1, 1, 1, kk))
		draw_set_transform(Vector2.ZERO)
	for v in voci:
		var a := sin(v[2] * PI) * k * 0.75
		Txt.draw(self, v[1].floor(), "~" + v[0] + "~", Color(luce, a), int(v[2] * 2.2 * v[0].length()) + 1)
	if ta > 0.01 and titolo != "":
		draw_rect(Rect2(0, 96, 480, 66), Color(0, 0, 0, ta * 0.35 * k))
		Txt.center(self, Vector2(240, 104 + (1 - ta) * 6), titolo, Color(1, 1, 1, ta * k), 2)
		draw_line(Vector2(240 - 100 * ta, 132), Vector2(240 + 100 * ta, 132), Color(luce, ta * k * 0.8))
		Txt.center(self, Vector2(240, 138 - (1 - ta) * 6), sotto, Color(luce, ta * k))
