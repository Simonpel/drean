extends "res://tools/clip.gd"
## Trailer di DREAN (solo build di debug). Il montaggio si fa in DaVinci Resolve: qui si girano solo le riprese,
## una inquadratura per volta, e si disegnano i cartelli. Tutto con tools\trailer.ps1 (vedi CONTESTO.md, §6d).
##   riprese:   Godot --path . --fixed-fps 30 --write-movie <cartella>\<nome>.png -- --debug=trailer:<nome>
##              il gioco vero a 480×270 (PNG + WAV, senza musica: la musica è quella del trailer); <nome>.json dice da quale fotogramma
##   cartelli:  Godot --path . -- --debug=cartelli:<cartella>      PNG 480×270 trasparenti, col font del gioco
## Il bot dei test gioca gli scontri (vedi clip.gd, _bot): i colpi che passano non tolgono vita.

const RIPRESE := ["orologio", "spot", "ufficio", "discesa", "domenica", "mare", "mercato", "archivio", "bianco",
	"nessuno", "ponte", "muro", "clara", "sveglia", "b_guardamare", "b_banco", "b_prof", "b_fermo", "b_quiete",
	"b_brace", "b_norden", "b_sonno", "stanza", "nucleo", "tetto", "titolo", "coda"]

## I cartelli: nome del file -> righe (scala 2 = lettere alte 14 pixel su 270)
const CARTELLI := {
	"trentun": ["Da trentun anni", "quasi tutti dormono."],
	"domande": ["Ivo Lenti entra nei sogni", "di chi fa domande."],
	"guardato": ["«Chi non guarda, di solito,", "non viene guardato.»"],
	"male": ["Non serve fare male", "a nessuno."],
}

var sopra: Node2D
var ora := ""          # la sveglia rossa grande ("" = niente)
var nero := 0.0
var copri := false     # nasconde l'aiuto dei tasti in basso nel titolo

func _ready() -> void:
	M = G.main
	W = M.world
	var p := arg.split(":")
	if p[0] == "cartelli":
		cartelli.call_deferred(p[1].replace("|", ":"))
		return
	var l := CanvasLayer.new()
	l.layer = 40
	add_child(l)
	sopra = Node2D.new()
	sopra.draw.connect(_disegna)
	l.add_child(sopra)
	riprendi.call_deferred(p[1])

func _process(dt: float) -> void:
	super(dt)
	if sopra: sopra.queue_redraw()

func _disegna() -> void:
	var s := sopra
	if nero > 0.0: s.draw_rect(Rect2(0, 0, 480, 270), Color(0.012, 0.01, 0.025, nero))
	if ora != "":
		var x := 240 - Txt.width(ora) * 3
		Txt.draw(s, Vector2(x + 2, 108), ora, Color(0.35, 0.03, 0.02), -1, 6)
		Txt.draw(s, Vector2(x, 106), ora, Color("ff4a3a"), -1, 6)
	if copri: s.draw_rect(Rect2(0, 246, 480, 24), Color("07060f"))

# ================================================================ riprese
func riprendi(nome: String) -> void:
	G.cfg.mus = 0.0   # la musica del gioco tace: rumori, voci e ambienti restano
	Snd.apply()
	Snd.music("silenzio", 0.01)
	M.menu.close()
	if not has_method("_r_" + nome):
		print("ERRORE: ripresa sconosciuta ", nome)
		get_tree().quit()
		return
	await call("_r_" + nome)
	var mp := Engine.get_write_movie_path()
	if mp != "":
		var f := FileAccess.open(mp.get_basename() + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"f0": f0, "n": Engine.get_process_frames() - f0}))
		f.close()
	print("ripresa ", nome, ": ", Engine.get_process_frames() - f0, " fotogrammi")
	get_tree().quit()

## Una battuta nel riquadro del gioco, poi Z dopo «resta» secondi (la successiva prende il posto senza richiudere il riquadro).
func battuta(chi: String, testo: String, resta: float) -> void:
	M.dlg.say(chi, testo)
	await fino(t + resta)
	await tocca("ok")

func cammina(d: String, s: float) -> void:
	premi(d, true)
	await fino(t + s)
	premi(d, false)

func metti(cx: float, cy: float, dir: String) -> void:
	W.player.position = Vector2(cx * 16 + 8, cy * 16 + 12)
	W.player.dirn = dir
	W.player.upd()

func _r_orologio() -> void:
	mappa("cli_stanza", "S", 0)
	nero = 1.0
	via()
	await fino(0.8)
	ora = "4:16"
	await fino(3.3)
	ora = "4:17"
	Snd.sfx("leva", 0.5, 0.6)
	await fino(5.5)

## Lo spot intero nella TV, poi Ivo a letto con gli occhi aperti (il prologo vero, prologo_ivo).
func _r_spot() -> void:
	mappa("cli_stanza", "S", 0, {"stato": 0, "_ivo_letto": 1})
	via()
	M.spot.play("casa", "Y", true)
	await fino(27.9)
	zitto = true
	await fino(29.0)
	M.dlg.run("prologo_ivo")
	await fino(32.6)
	await tocca("ok")
	await fino(35.4)
	await tocca("ok")
	await fino(38.2)
	await tocca("ok")
	await fino(40.0)

func _r_ufficio() -> void:
	mappa("quiete", "1", 1, {"stato": 0})
	metti(10, 8, "up")
	zitto = true
	via()
	await fino(0.8)
	await battuta("quiete", "Capita di dimenticarsi. Fa parte del benessere.", 3.4)
	await battuta("quiete", "Ha una bella andatura, sa? Riconosco sempre quando è lei.", 3.6)
	await fino(t + 0.8)

func _r_discesa() -> void:
	mappa("sala_veli", "1", 1, {"stato": 1})
	metti(17, 6, "down")
	zitto = true
	via()
	await fino(0.6)
	await M.sogno.scendi("dom_viale", "S", "domenica", "I", "Domenica")
	await fino(t + 1.5)

func _passeggia(id: String, segno: String, cap: int, d: String, flag := {}) -> void:
	mappa(id, segno, cap, flag)
	zitto = true
	via()
	await fino(0.4)
	await cammina(d, 4.6)
	await fino(t + 0.6)

func _r_domenica() -> void: await _passeggia("dom_piazza", entrata("dom_piazza"), 1, "dx")
func _r_mare() -> void: await _passeggia("mar_spiaggia", entrata("mar_spiaggia"), 2, "dx")
func _r_mercato() -> void: await _passeggia("mer_vie", entrata("mer_vie"), 3, "dx")
func _r_archivio() -> void: await _passeggia("arc_corsie", entrata("arc_corsie"), 4, "dx")
func _r_bianco() -> void: await _passeggia("bia_corsia", entrata("bia_corsia"), 5, "dx")
func _r_nucleo() -> void: await _passeggia("nuc_mare", "1", 7, "dx", {"olmo_sveglio": 1, "bruna_sveglia": 1, "zeno_amico": 1, "gregorio_amico": 1, "pim_amico": 1})

## «C'è un buco.» «A me non risulta.» (pro_cartello2, il dialogo vero, detto qui riga per riga)
func _r_nessuno() -> void:
	mappa("prova", "C", 0, {"k_prova_M": 1})
	metti(8, 8, "down")
	zitto = true
	via()
	await fino(0.6)
	await battuta("nessuno", "Va bene. Per uscire è giù di lì.", 2.6)
	await battuta("ivo", "C'è un buco.", 1.8)
	await battuta("nessuno", "A me non risulta.", 2.0)
	await battuta("", "Lo dice con gli occhi chiusi.", 2.6)
	await fino(t + 0.5)

## Sul bordo del vuoto: chiude gli occhi e il ponte c'è.
func _r_ponte() -> void:
	mappa("prova", "C", 0, {"k_prova_M": 1})
	W.player.position = Vector2(6 * 16 + 8, 16 * 16 - 1)
	W.player.dirn = "right"
	W.player.upd()
	zitto = true
	via()
	await fino(0.8)
	premi("dx", true)
	while W.player.position.x < 8 * 16 + 2: await get_tree().process_frame
	premi("dx", false)
	await fino(t + 0.35)
	premi("occhi", true)
	await fino(t + 0.45)
	premi("dx", true)
	while W.player.position.x < 15 * 16 + 4 and t < 9.0: await get_tree().process_frame
	premi("dx", false)
	await fino(t + 0.2)
	premi("occhi", false)
	await fino(t + 1.2)

## Un muro che non si scansa, gli occhi che si chiudono, poi i colpi veri del Guardamare (come in clip.gd, senza scritte).
func _r_muro() -> void:
	await _occhi()

func _r_clara() -> void:
	var B = M.battle
	scontro("clara", "spiral:rate=.16,sp=70,arms=3", "Era buono?", 1.0)
	for i in 45: B._dodge(1.0 / 60.0, true)
	B.inv = 0.05
	via()
	bot = true
	await fino(6.5)

## Il menu sullo SVEGLIA, la Lucidità piena, e la nonna che si sveglia.
func _r_sveglia() -> void:
	var B = M.battle
	var E: Dictionary = load("res://data/enemies.gd").DATA["nonna"]
	scontro("nonna", E.pats[0], "", 1.0)
	B.luc = 0.0
	via()
	bot = true
	await fino(1.6)
	bot = false
	B.B.clear()
	B.LZ.clear()
	B.state = "menu"
	B.msel = 1
	B.luc = 100.0
	B._say("Si è seduta. Ha chiuso gli occhi un momento, poi li ha riaperti di scatto.")
	await fino(3.0)
	B.msel = 2
	Snd.sfx("muovi")
	await fino(3.35)
	B.msel = 3
	Snd.sfx("muovi")
	await fino(4.1)
	Snd.sfx("ok")
	B._end("wake")
	await fino(7.5)

func _boss(id: String, fase := 0) -> void:
	var E: Dictionary = load("res://data/enemies.gd").DATA[id]
	var pat: String = E.phases[fase][1].pats[0]
	scontro(id, pat, E.get("uno", ""), float(E.get("lv", 1)))
	var B = M.battle
	for i in 30: B._dodge(1.0 / 60.0, true)
	B.inv = 0.05
	via()
	bot = true
	await fino(5.0)

func _r_b_guardamare() -> void: await _boss("guardamare", 1)
func _r_b_banco() -> void: await _boss("banco")
func _r_b_prof() -> void: await _boss("prof")
func _r_b_fermo() -> void: await _boss("fermo")
func _r_b_quiete() -> void: await _boss("quiete")
func _r_b_brace() -> void: await _boss("brace")
func _r_b_norden() -> void: await _boss("norden")
func _r_b_sonno() -> void: await _boss("sonno")

## La stanza sette: la bambina che non dorme, il padre che cuce.
func _r_stanza() -> void:
	mappa("cli_stanza", "S", 0)
	zitto = true
	via()
	await fino(0.5)
	await cammina("dx", 1.6)
	await fino(4.5)

## Sul tetto, sotto la pioggia: Brace (tet_brace6).
func _r_tetto() -> void:
	mappa("tetto", "1", 2, {"brace_nota": 1})
	metti(23, 18, "up")
	zitto = true
	via()
	await fino(1.0)
	await battuta("brace", "Guarda giù.", 2.0)
	await battuta("", "Guardo giù. Al decimo piano le finestre finiscono. Al nono finisce anche il palazzo.", 4.6)
	await battuta("brace", "Ti ricordi com'era tenere i piedi per terra? Non è un modo di dire.", 4.4)
	await battuta("brace", "Io ti aspetto in fondo.", 2.8)
	await fino(t + 0.6)

## La schermata del titolo vera (l'occhio che sbatte, DREAN), senza voci né aiuto dei tasti.
func _r_titolo() -> void:
	mappa("cli_stanza", "S", 0)
	G.cfg["finale_visto"] = 0
	M.menu.open_title()
	M.menu.items = []
	copri = true
	via()
	await fino(10.5)

## Dopo il titolo, la battuta per chiudere.
func _r_coda() -> void:
	mappa("prova", "C", 0, {"k_prova_M": 1})
	metti(8, 8, "down")
	zitto = true
	via()
	await fino(0.5)
	await battuta("nessuno", "Io non sono nessuno, eh. Non dia retta a me.", 3.6)
	await fino(t + 0.4)

# ================================================================ cartelli
## PNG 480×270 trasparenti: il montaggio li ingrandisce 8 volte senza sfumare (pixel netti, come il gioco).
func cartelli(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var sv := SubViewport.new()
	sv.size = Vector2i(480, 270)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	var foglio := Node2D.new()
	sv.add_child(foglio)
	var lavori := {}
	for k in CARTELLI: lavori[k] = _cartellone.bind(foglio, CARTELLI[k])
	lavori["credito"] = func(): Txt.center(foglio, Vector2(240, 214), "un gioco di Simone Pellegrini", Color(0.78, 0.76, 0.86))
	lavori["presto"] = func(): Txt.center(foglio, Vector2(240, 230), "PROSSIMAMENTE", Color("ff8a3c"))
	lavori["early"] = func(): Txt.draw(foglio, Vector2(10, 255), "EARLY FOOTAGE", Color(1, 1, 1, 0.72))
	for k in lavori:
		for c in foglio.draw.get_connections(): foglio.draw.disconnect(c.callable)
		foglio.draw.connect(lavori[k])
		foglio.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		img.save_png(cartella.path_join(k + ".png"))
		print("cartello ", k)
	get_tree().quit()

func _cartellone(foglio: Node2D, righe: Array) -> void:
	var y := 135 - righe.size() * 11
	for r in righe:
		Txt.center(foglio, Vector2(242, y + 2), r, Color(0.16, 0.13, 0.32), 2)
		Txt.center(foglio, Vector2(240, y), r, Color(0.94, 0.92, 1.0), 2)
		y += 22
