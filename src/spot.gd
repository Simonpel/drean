extends Node2D
## Lo spot delle Andrelline, nel prologo: una vecchia pubblicità della DREAN (trentun anni prima) che alla fine
## rimpicciolisce dentro la TV di casa di Ivo. Nessuno la spiega.   Comando negli script:  spot mappa:segno
## La mappa deve avere la TV come oggetto V. Z tenuto premuto un secondo la salta (per chi la conosce già).

const SHOTS := [   # fotogramma (assets/spot), secondi, scritta grande, scritta piccola
	["s1a", 1.6, "", ""],
	["s1b", 2.4, "DREAN", "presenta"],
	["s2", 6.0, "Ancora sveglio?", ""],
	["s3", 6.0, "Dormi.", "E nel sogno sei sveglio."],
	["s4", 4.0, "Per tutta la famiglia.", ""],
	["s5", 4.0, "", "Cucite a mano, una per una."],
	["s6", 4.0, "Ve lo diamo noi.", ""],
]
const AVVERTENZE := "Tenere fuori dalla portata dei bambini.   Leggere attentamente le avvertenze.   Non usare alla guida."

var tex := {}
var t := 0.0          # secondi dall'inizio dello spot
var corre := false    # il tempo dello spot scorre (fermo mentre rimpicciolisce)
var shot := 0
var st := 0.0         # secondi dentro lo stacco
var r := Rect2(0, 0, 480, 270)
var alfa := 1.0
var tieni := 0.0
var lettore: AudioStreamPlayer

func _ready() -> void:
	visible = false
	lettore = AudioStreamPlayer.new()
	add_child(lettore)

func durata() -> float:
	var d := 0.0
	for s in SHOTS: d += s[1]
	return d

## nascondi: chi si gioca non si vede all'arrivo (nel prologo Ivo è già nel letto, disegnato nel letto stesso)
func play(map: String, mark: String, nascondi := false) -> void:
	var M = G.main
	if M.auto:
		M.world.load_map(map, mark)
		if nascondi: M.world.player.visible = false
		M.lid.set_shader_parameter("aperto", 1.0)
		return
	for s in SHOTS:
		if not tex.has(s[0]): tex[s[0]] = load("res://assets/spot/%s.png" % s[0])
	Snd.music("silenzio", 1.0)
	Snd.amb("")
	t = 0.0
	st = 0.0
	shot = 0
	tieni = 0.0
	alfa = 1.0
	r = Rect2(0, 0, 480, 270)
	var w: AudioStreamWAV = (load("res://assets/music/spot.wav") as AudioStreamWAV).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_DISABLED
	lettore.stream = w
	lettore.volume_db = Snd._vol()
	lettore.play()
	visible = true
	corre = true
	var fine := durata()
	while t < fine:
		await get_tree().process_frame
		tieni = tieni + get_process_delta_time() if Input.is_action_pressed("ok") else 0.0
		if tieni > 1.0:
			create_tween().tween_property(lettore, "volume_db", -60.0, 0.8)
			break
	corre = false
	shot = SHOTS.size() - 1
	tieni = 0.0
	# dietro c'è già la stanza di Ivo: lo spot finisce dentro la sua TV
	M.world.load_map(map, mark)
	if nascondi: M.world.player.visible = false
	M.lid.set_shader_parameter("aperto", 1.0)
	var dst := Rect2(233, 129, 14, 11)
	var tv = M.world.get_ent("V")
	if tv: dst = Rect2(tv.position + M.world.position + Vector2(-9, -18), Vector2(14, 11))
	var tw := create_tween()
	tw.tween_property(self, "r", dst, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "alfa", 0.0, 0.7)
	await tw.finished
	visible = false

func _process(dt: float) -> void:
	if not visible: return
	if corre: t += dt
	var a := 0.0
	shot = SHOTS.size() - 1
	for i in SHOTS.size():
		if t < a + SHOTS[i][1]:
			shot = i
			break
		a += SHOTS[i][1]
	st = t - a if corre else SHOTS[shot][1]
	queue_redraw()

func _draw() -> void:
	var s: Array = SHOTS[shot]
	var tx: Texture2D = tex.get(s[0])
	if tx == null: return
	draw_set_transform(r.position, 0, Vector2(r.size.x / 480.0, r.size.y / 270.0))
	var a := alfa
	draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.02, 0.04, a))
	# lento avvicinamento dentro ogni stacco
	var z := 1.0 + 0.06 * clampf(st / float(s[1]), 0.0, 1.0)
	var src := Rect2(Vector2(80, 45) * (1.0 - 1.0 / z), Vector2(160, 90) / z)
	draw_texture_rect_region(tx, Rect2(0, 0, 480, 270), src, Color(1, 1, 1, a))
	# i colori che sbavano, come sui televisori vecchi
	draw_texture_rect_region(tx, Rect2(2, 0, 480, 270), src, Color(1, 0.25, 0.2, 0.1 * a))
	draw_texture_rect_region(tx, Rect2(-2, 0, 480, 270), src, Color(0.2, 0.45, 1, 0.1 * a))
	_scritte(s, a)
	for y in range(0, 270, 3): draw_rect(Rect2(0, y, 480, 1), Color(0, 0, 0, 0.16 * a))
	draw_rect(Rect2(0, fposmod(t * 46.0, 330.0) - 30.0, 480, 24), Color(1, 1, 1, 0.035 * a))
	for i in 7: draw_rect(Rect2(i * 3, i * 3, 480 - i * 6, 270 - i * 6), Color(0, 0, 0, 0.07 * a), false, 3.0)
	if corre and st < 0.14: draw_rect(Rect2(0, 0, 480, 270), Color(1, 1, 1, (0.14 - st) / 0.14 * 0.22 * a))
	if tieni > 0.12: draw_arc(Vector2(460, 250), 7, -PI / 2, -PI / 2 + TAU * minf(1.0, tieni), 20, Color(1, 1, 1, 0.8), 2.0)
	draw_set_transform(Vector2.ZERO)

func _scritte(s: Array, a: float) -> void:
	var ca := clampf(st / 0.3, 0.0, 1.0) * a
	var bianco := Color(1, 1, 1, ca)
	s = [s[0], s[1], G.t(s[2]), G.t(s[3])]   # in inglese, le scritte tradotte
	match s[0]:
		"s1b":
			Txt.center(self, Vector2(240, 168), s[2], Color(0.95, 0.93, 1, ca), 3)
			Txt.center(self, Vector2(240, 210), s[3], Color(0.75, 0.7, 1, ca))
		"s5":
			Txt.center(self, Vector2(234, 132), "ANDRELLINE", Color(0.17, 0.14, 0.44, a))
			Txt.center(self, Vector2(390, 84), G.bi("NOVITÀ", "NEW!"), Color(0.55, 0.22, 0.06, a))
			draw_rect(Rect2(0, 232, 480, 22), Color(0, 0, 0, 0.35 * ca))
			Txt.shadow(self, Vector2(240 - Txt.width(s[3]) / 2.0, 236), s[3], bianco)
		"s6":
			Txt.center(self, Vector2(242, 158), s[2], Color(0, 0, 0, 0.6 * ca), 2)
			Txt.center(self, Vector2(240, 156), s[2], bianco, 2)
			Txt.center(self, Vector2(240, 190), "DREAN", Color(0.75, 0.7, 1, ca), 2)
			var x := 480.0 - st * 150.0
			Txt.draw(self, Vector2(x, 252), G.t(AVVERTENZE), Color(1, 1, 1, 0.7 * a))
		_:
			if s[2] == "" and s[3] == "": return
			var h := 30 if s[3] == "" else 44
			draw_rect(Rect2(0, 222, 480, h), Color(0, 0, 0, 0.35 * ca))
			Txt.center(self, Vector2(241, 227), s[2], Color(0, 0, 0, 0.6 * ca), 2)
			Txt.center(self, Vector2(240, 226), s[2], bianco, 2)
			if s[3] != "": Txt.shadow(self, Vector2(240 - Txt.width(s[3]) / 2.0, 252), s[3], bianco)
