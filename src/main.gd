extends Node
## Regia: crea i livelli (mondo, battaglia, luce, interfaccia, palpebra) e passa dall'uno all'altro.

var world
var battle
var dlg
var sogno
var spot
var menu
var amb: ShaderMaterial
var lid: ShaderMaterial
var mode := "title"      # title, world, battle
var glitch := 0.0
var auto := false        # usato dai test automatici
var picks: Array = []    # scelte preferite nei test

func _ready() -> void:
	G.main = self
	world = load("res://src/world.gd").new()
	add_child(world)
	battle = load("res://src/battle.gd").new()
	_layer(10).add_child(battle)
	var ar := _rect(15, "ambiente")
	amb = ar.material
	dlg = load("res://src/dialogue.gd").new()
	menu = load("res://src/menu.gd").new()
	_layer(20).add_child(menu)
	lid = _rect(25, "palpebra").material
	sogno = load("res://src/sogno.gd").new()
	_layer(26).add_child(sogno)
	spot = load("res://src/spot.gd").new()
	_layer(27).add_child(spot)   # sopra la palpebra: lo spot si vede a occhi chiusi, poi finisce nella TV
	_layer(28).add_child(dlg)   # sopra la palpebra: si parla anche a occhi chiusi
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--debug=") and OS.is_debug_build():
			var d = load("res://tools/debug.gd").new()
			d.arg = a.substr(8)
			add_child(d)
			return
	menu.open_title()

func _layer(n: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = n
	add_child(l)
	return l

func _rect(layer: int, shader: String) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(480, 270)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/shaders/%s.gdshader" % shader)
	r.material = m
	_layer(layer).add_child(r)
	return r

func _process(dt: float) -> void:
	glitch = maxf(0.0, glitch - dt * 1.4)
	amb.set_shader_parameter("glitch", glitch)
	amb.set_shader_parameter("crt", 1.0 if G.cfg.crt else 0.0)
	amb.set_shader_parameter("luce", float(G.cfg.get("luce", 0.5)))   # opzione Luminosità (0,5 = come è disegnato)
	world.over.visible = mode == "world"
	if mode == "world": world.light(amb)
	elif mode == "battle": battle.light(amb)
	else:
		amb.set_shader_parameter("tinta", Color.WHITE)
		amb.set_shader_parameter("buio", 0.0)
		amb.set_shader_parameter("chiusi", 0.0)

## Una foto della DREAN (comando «foto id» negli script): il mondo com'è in quel momento, senza il riquadro dei dialoghi,
## un pezzo di 240x135 attorno al centro. Finisce nei titoli di coda (menu.gd). Nei test senza schermo non si scatta.
const FOTO_W := 240
const FOTO_H := 135
func foto(id: String) -> void:
	if auto or DisplayServer.get_name() == "headless" or mode != "world": return
	var dl: CanvasLayer = dlg.get_parent()
	dl.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	dl.visible = true
	if img == null or img.is_empty(): return
	if img.get_size() != Vector2i(480, 270): img.resize(480, 270, Image.INTERPOLATE_NEAREST)
	var c := Vector2i(480 / 2, 270 / 2)
	img = img.get_region(Rect2i(c - Vector2i(FOTO_W / 2, FOTO_H / 2), Vector2i(FOTO_W, FOTO_H)))
	DirAccess.make_dir_recursive_absolute("user://foto")
	if img.save_png(G.foto_path(id)) == OK: G.f["foto_" + id] = 1

func busy() -> bool:
	return dlg.active or menu.active or mode != "world"

# ------------------------------------------------------------ transizioni
func eye(open: bool, t := 0.35) -> void:
	if auto: t = 0.0
	var a: float = 0.0 if open else 1.0
	if t <= 0.0:
		lid.set_shader_parameter("aperto", 1.0 - a)
		await get_tree().process_frame
		return
	var tw := create_tween()
	tw.tween_method(func(v): lid.set_shader_parameter("aperto", v), a, 1.0 - a, t).set_trans(Tween.TRANS_SINE)
	await tw.finished

func start_new() -> void:
	G.new_game()
	# si comincia nella stanza sette, trentun anni prima; lo spot porta poi a casa di Ivo (G.map torna "casa")
	G.map = "cli_stanza"
	G.mark = "S"
	await enter_world("prologo")

func start_load() -> void:
	if not G.load_game(): return
	await enter_world("")

func enter_world(label: String) -> void:
	await eye(false, 0.6)
	menu.close()
	mode = "world"
	world.frozen = false
	world.load_map(G.map, G.mark)
	if label == "": await eye(true, 0.6)
	else: dlg.run(label)

func to_title() -> void:
	world.frozen = true
	await eye(false, 0.8)
	G.has_game = false
	dlg.stop()
	battle.visible = false
	world.unload()
	mode = "title"
	menu.open_title()
	await eye(true, 0.5)

func warp(map: String, mark: String, quick := false) -> void:
	world.frozen = true
	await eye(false, 0.1 if quick else 0.28)
	world.load_map(map, mark)
	await eye(true, 0.1 if quick else 0.28)
	world.frozen = false

func fight(id: String) -> String:
	var prev := Snd.now
	world.frozen = true
	if id != "conta": Snd.sfx("avviso")   # contare le stelle con Andrea non è un agguato
	if not auto and id != "conta":
		for i in 3:
			await eye(false, 0.07)
			await eye(true, 0.07)
	await eye(false, 0.2)
	mode = "battle"
	var r: String = await battle.start(id)
	if r == "dead":
		dlg.stop()   # lo script che aveva aperto lo scontro finisce qui
		to_title()
		return r
	mode = "world"
	battle.visible = false
	world.frozen = false
	Snd.music(prev)
	world.grace = 1.5
	await eye(true, 0.3)
	return r
