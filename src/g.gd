extends Node
## Stato globale del gioco: flag di storia, statistiche, inventario, salvataggi, input.

var SAVE := "user://drean_save.json"
var CFG := "user://drean_config.json"   # i test lo cambiano, per non toccare le impostazioni vere

const ITEMS := {
	"caffe": {n = "Caffè del distributore", d = "Non sa di niente. +8", hp = 8, p = 4},
	"panino": {n = "Panino", d = "Tiepido. +14", hp = 14, p = 7},
	"torta": {n = "Torta", d = "Sa un po' di detersivo. +22", hp = 22, p = 12},
	"sale": {n = "Caramella al sale", d = "Pizzica. +12", hp = 12, p = 6},
	"lampara": {n = "Goccia di lampara", d = "Scalda la gola. +30", hp = 30, p = 18},
	"gettone": {n = "Gettone di sonno", d = "C'è un nome inciso. +18", hp = 18, p = 10},
	"liquirizia": {n = "Liquirizia amara", d = "Amarissima. +26", hp = 26, p = 14},
	"latte": {n = "Latte caldo", d = "Con la pellicina. +40", hp = 40, p = 20},
	"pillola": {n = "Pillola bianca", d = "Senza foglietto. +35", hp = 35, p = 18},
	"espresso": {n = "Espresso", d = "Brucia. +60", hp = 60, p = 30},
	"mela": {n = "Mela", d = "Ammaccata. +45", hp = 45, p = 25},
}
const EQUIP := {
	"penna": {n = "Penna aziendale", slot = "mano", atk = 0, def = 0, d = "Dell'ufficio."},
	"tagliacarte": {n = "Tagliacarte", slot = "mano", atk = 3, def = 0, d = "Attacco +3."},
	"remo": {n = "Remo spezzato", slot = "mano", atk = 6, def = 0, d = "Attacco +6."},
	"martelletto": {n = "Martelletto d'asta", slot = "mano", atk = 9, def = 0, d = "Attacco +9."},
	"gesso": {n = "Gesso eterno", slot = "mano", atk = 12, def = 1, d = "Attacco +12, Difesa +1."},
	"chiave": {n = "Chiave inglese", slot = "mano", atk = 16, def = 0, d = "Attacco +16. Pesa davvero."},
	"cravatta": {n = "Cravatta allentata", slot = "collo", atk = 0, def = 0, d = "La mia."},
	"sciarpa": {n = "Sciarpa di Clara", slot = "collo", atk = 0, def = 1, d = "Difesa +1."},
	"salvagente": {n = "Collana-salvagente", slot = "collo", atk = 0, def = 2, d = "Difesa +2."},
	"papillon": {n = "Papillon truccato", slot = "collo", atk = 0, def = 2, blink = .15, d = "Difesa +2, palpebre più svelte."},
	"campanella": {n = "Campanella di scuola", slot = "collo", atk = 0, def = 3, blink = .2, d = "Difesa +3, palpebre più svelte."},
	"benda": {n = "Benda di Brace", slot = "collo", atk = 2, def = 4, blink = .25, d = "Attacco +2, Difesa +4."},
}
const LUC_STEPS := [3, 7, 12, 18, 25, 33, 42]
const CALLO_STEPS := [20, 55, 110, 190, 300, 440, 620]
const CAPS := ["4:17", "I — Domenica", "II — Mareferma", "III — Il Mercato", "IV — L'Archivio", "V — Il Bianco", "VI — Di nuovo", "VII — La Veglia"]

var f := {}            # flag di storia
var hp := 20
var maxhp := 20
var base_atk := 9
var grado := 0         # cresce staccando (violenza)
var lucidita := 0      # cresce svegliando
var ore := 10          # moneta
var inv: Array = []
var notes: Array = []
var bag_eq: Array = ["penna", "cravatta"]
var eq := {"mano": "penna", "collo": "cravatta"}
var map := ""
var mark := ""
var time := 0.0
var has_game := false
var main                # riferimento al nodo Main
var cfg := {"mus": 0.7, "sfx": 0.8, "full": false, "shake": true, "fast": false, "crt": true, "easy": false, "finale_visto": 0, "netti": true, "luce": 0.5, "tasti": {}, "lingua": "it"}   # finale_visto: 0 mai, 1 visto (il titolo deve ancora ricomporsi), 2 già ricomposto

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_setup_input()
	load_cfg()

func _process(dt: float) -> void:
	if has_game: time += dt
	tasti_cool = maxf(0.0, tasti_cool - dt)
	if Input.is_action_just_pressed("schermo"):
		cfg.full = not cfg.full
		apply_cfg()
		save_cfg()

const DEF_TASTI := {
	"su": [KEY_UP, KEY_W, -1, JOY_BUTTON_DPAD_UP], "giu": [KEY_DOWN, KEY_S, -1, JOY_BUTTON_DPAD_DOWN],
	"sx": [KEY_LEFT, KEY_A, -1, JOY_BUTTON_DPAD_LEFT], "dx": [KEY_RIGHT, KEY_D, -1, JOY_BUTTON_DPAD_RIGHT],
	"ok": [KEY_Z, KEY_ENTER, KEY_SPACE, JOY_BUTTON_A], "occhi": [KEY_X, KEY_SHIFT, -1, JOY_BUTTON_B],
	"menu": [KEY_C, KEY_ESCAPE, KEY_TAB, JOY_BUTTON_START], "schermo": [KEY_F11, KEY_F4, -1, -1],
	"corri": [KEY_CTRL, KEY_V, -1, JOY_BUTTON_X],   # tenuto premuto: Ivo va una volta e mezza più svelto
}
## I tasti che si possono cambiare (nel fascicolo, pagina TASTI, e nelle opzioni del titolo). Si cambia il tasto principale;
## gli altri di prima restano, tranne quelli che ora fanno un'altra cosa. F11 e F4 restano per lo schermo.
const RIMAPPA := ["su", "giu", "sx", "dx", "ok", "occhi", "menu", "corri"]
const NOMI_AZ := {"su": "su", "giu": "giù", "sx": "sinistra", "dx": "destra", "ok": "parlare, prendere", "occhi": "occhi", "menu": "fascicolo", "corri": "correre"}
var attesa := ""        # azione che aspetta il tasto nuovo
var tasti_cool := 0.0   # subito dopo aver cambiato un tasto, i menu non leggono niente

func _setup_input() -> void:
	for a in DEF_TASTI:
		InputMap.add_action(a, 0.4)
		if DEF_TASTI[a][3] != -1:
			var j := InputEventJoypadButton.new()
			j.button_index = DEF_TASTI[a][3]
			InputMap.action_add_event(a, j)
	for x in [["sx", JOY_AXIS_LEFT_X, -1.0], ["dx", JOY_AXIS_LEFT_X, 1.0], ["su", JOY_AXIS_LEFT_Y, -1.0], ["giu", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = x[1]
		e.axis_value = x[2]
		InputMap.action_add_event(x[0], e)
	applica_tasti()

func primo(a: String) -> int:
	var t: Dictionary = cfg.get("tasti", {})
	return int(t.get(a, DEF_TASTI[a][0]))

func applica_tasti() -> void:
	var prim := {}
	for a in RIMAPPA: prim[a] = primo(a)
	var usati: Array = prim.values()
	for a in DEF_TASTI:
		for e in InputMap.action_get_events(a):
			if e is InputEventKey: InputMap.action_erase_event(a, e)
		var keys: Array = []
		if prim.has(a): keys.append(prim[a])
		for i in 3:
			var k: int = DEF_TASTI[a][i]
			if k != -1 and not k in keys and not k in usati: keys.append(k)
		for k in keys:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)

## Mette il tasto pk come principale dell'azione a. Se un'altra azione lo aveva come principale, prende quello vecchio (si scambiano).
func rimappa(a: String, pk: int) -> bool:
	if pk == 0 or pk in [KEY_F11, KEY_F4]: return false
	var t: Dictionary = cfg.get("tasti", {}).duplicate()
	var vecchio := primo(a)
	for b in RIMAPPA:
		if b != a and primo(b) == pk: t[b] = vecchio
	t[a] = pk
	cfg["tasti"] = t
	applica_tasti()
	save_cfg()
	return true

func tasti_come_prima() -> void:
	cfg["tasti"] = {}
	applica_tasti()
	save_cfg()

func _input(e: InputEvent) -> void:
	if attesa == "": return
	if e is InputEventJoypadButton and e.pressed:   # col gamepad non si cambiano: un pulsante annulla l'attesa
		attesa = ""
		tasti_cool = 0.25
		Snd.sfx("annulla")
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or not e.pressed or e.echo: return
	if rimappa(attesa, e.physical_keycode): Snd.sfx("ok")
	else: Snd.sfx("annulla")
	attesa = ""
	tasti_cool = 0.25
	get_viewport().set_input_as_handled()

## Il nome corto di un tasto, da scrivere a schermo.
func nome_tasto(pk: int) -> String:
	match pk:
		KEY_UP: return "▲"
		KEY_DOWN: return "▼"
		KEY_LEFT: return "◄"
		KEY_RIGHT: return "►"
		KEY_SPACE: return bi("Spazio", "Space")
		KEY_ENTER: return bi("Invio", "Enter")
		KEY_ESCAPE: return "Esc"
		KEY_CTRL: return "Ctrl"
		KEY_SHIFT: return "Shift"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
		KEY_BACKSPACE: return bi("Canc", "Bksp")
	var s := OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(pk) if DisplayServer.get_name() != "headless" else pk)
	return s if s != "" else "?"

func nome_az(a: String) -> String:
	return t(NOMI_AZ[a])

func tasto(a: String) -> String:
	return nome_tasto(primo(a))

## Nei dialoghi {occhi}, {ok}, {menu}, {corri} diventano il tasto che c'è adesso.
func con_tasti(s: String) -> String:
	if s.find("{") < 0: return s
	for a in RIMAPPA: s = s.replace("{%s}" % a, tasto(a))
	return s

func dir() -> Vector2:
	return Input.get_vector("sx", "dx", "su", "giu")

func hit(a: String) -> bool:
	if attesa != "" or tasti_cool > 0.0: return false   # si sta cambiando un tasto: quel tasto non deve fare anche altro
	return Input.is_action_just_pressed(a)

# ------------------------------------------------------------ flag e condizioni
func fl(k: String) -> int:
	return int(f.get(k, 0))

## "a", "!a", "a>=2", "a==1", "a<3" uniti da "&"
func cond(s: String) -> bool:
	s = s.strip_edges()
	if s == "": return true
	for p in s.split("&"):
		p = p.strip_edges()
		var ok := false
		var done := false
		for op in [">=", "<=", "==", "!=", ">", "<"]:
			var i := p.find(op)
			if i > 0:
				var a := val(p.substr(0, i).strip_edges())
				var rs := p.substr(i + op.length()).strip_edges()
				var b := int(rs) if rs.is_valid_int() else val(rs)
				match op:
					">=": ok = a >= b
					"<=": ok = a <= b
					"==": ok = a == b
					"!=": ok = a != b
					">": ok = a > b
					"<": ok = a < b
				done = true
				break
		if not done:
			ok = fl(p.substr(1)) == 0 if p.begins_with("!") else val(p) != 0
		if not ok: return false
	return true

func val(k: String) -> int:
	match k:
		"ore": return ore
		"hp": return hp
		"indole": return indole()
		"svegli": return fl("svegli")
		"staccati": return fl("staccati")
	return fl(k)

## Com'è Ivo adesso: nei sogni si sciupa a ogni capitolo; con le mani fasciate se ha abbattuto più di quanti ha svegliato.
## Nella realtà (e da Andrea, al cap. VII) è il corpo della cuccetta. Nessuno lo commenta.
func ivo_spr(mappa_dice := "") -> String:
	if mappa_dice != "": return mappa_dice
	var c := fl("cap")
	if c >= 7: return "ivo2"
	var s := "ivo" if c <= 1 else ("ivo_b" if c <= 3 else "ivo_c")
	if indole() == 2: s += "_m" if s == "ivo" else "m"
	return s

func ivo_face() -> String:
	var c := fl("cap")
	if c >= 7: return "ivo2"
	return "ivo" if c <= 1 else ("ivo_b" if c <= 3 else "ivo_c")

## 0 = mite, 1 = misto, 2 = duro
func indole() -> int:
	var a := fl("svegli")
	var b := fl("staccati")
	if b == 0 or a >= b * 4: return 0
	if b > a: return 2
	return 1

# ------------------------------------------------------------ statistiche
func atk() -> int:
	return base_atk + grado * 3 + int(EQUIP[eq.mano].atk) + int(EQUIP[eq.collo].atk)

func def() -> int:
	return int(EQUIP[eq.mano].def) + int(EQUIP[eq.collo].def)

func blink_cd() -> float:
	return maxf(0.55, 1.5 - lucidita * 0.09 - EQUIP[eq.collo].get("blink", 0.0))

func add_wake(n := 1) -> String:
	f["svegli"] = fl("svegli") + n
	var l := 0
	for s in LUC_STEPS:
		if fl("svegli") >= s: l += 1
	if l > lucidita:
		lucidita = l
		maxhp += 4
		hp = maxhp
		return bi("Ci vedi un po' meglio. Veglia massima +4.", "You see a little better. Max Waking +4.")
	return ""

func add_callo(n: int) -> String:
	f["staccati"] = fl("staccati") + 1
	f["callo"] = fl("callo") + n
	var l := 0
	for s in CALLO_STEPS:
		if fl("callo") >= s: l += 1
	if l > grado:
		grado = l
		maxhp += 6
		hp = maxhp
		return bi("Le mani fanno meno male. Attacco +3, Veglia massima +6.", "Your hands hurt less. Attack +3, Max Waking +6.")
	return ""

func heal(n: int) -> void:
	hp = clampi(hp + n, 0, maxhp)

func give(id: String) -> bool:
	if EQUIP.has(id):
		if id not in bag_eq: bag_eq.append(id)
		return true
	if inv.size() >= 10: return false
	inv.append(id)
	return true

func item_name(id: String) -> String:
	return t(ITEMS[id].n if ITEMS.has(id) else EQUIP[id].n)

func item_desc(id: String) -> String:
	return t(ITEMS[id].d if ITEMS.has(id) else EQUIP[id].d)

# ------------------------------------------------------------ lingua
## Il gioco è scritto in italiano; con un'altra lingua le scritte passano da qui a schermo (vedi src/lingua.gd).
var TR := {}
var _tr_di := ""
## ctx: dove sta la frase (l'etichetta dello script, o "e:" + id del nemico); si prova prima lì, poi da sola.
func t(s: String, ctx := "") -> String:
	if s == "" or cfg.get("lingua", "it") == "it": return s
	if ctx != "":
		var k := ctx + "|" + s
		if TR.has(k): return TR[k]
	return TR.get(s, s)

func en() -> bool:
	return cfg.get("lingua", "it") != "it"

## Sceglie tra due scritte del codice: la prima in italiano, la seconda in inglese.
func bi(it: String, en_s: String) -> String:
	return en_s if en() else it

func carica_lingua() -> void:
	var lg: String = cfg.get("lingua", "it")
	if lg == _tr_di: return
	_tr_di = lg
	TR = load("res://src/lingua.gd").costruisci(lg).tr if lg != "it" else {}

func cambia_lingua() -> void:
	var L: Array = load("res://src/lingua.gd").LINGUE
	cfg["lingua"] = L[(L.find(cfg.get("lingua", "it")) + 1) % L.size()]
	carica_lingua()

func nome_lingua() -> String:
	return load("res://src/lingua.gd").NOMI[cfg.get("lingua", "it")]

# ------------------------------------------------------------ salvataggi
## Le foto della DREAN (main.foto) stanno accanto al salvataggio, una per momento: valgono quelle col flag foto_<id>.
func foto_path(id: String) -> String:
	return "user://foto/%s_%s.png" % [SAVE.get_file().get_basename(), id]

func new_game() -> void:
	f = {}
	notes = []
	hp = 20; maxhp = 20; grado = 0; lucidita = 0; ore = 10
	inv = ["caffe"]
	bag_eq = ["penna", "cravatta"]
	eq = {"mano": "penna", "collo": "cravatta"}
	time = 0.0
	map = "casa"
	mark = "S"
	has_game = true

func save_game() -> void:
	var d := {"f": f, "hp": hp, "maxhp": maxhp, "grado": grado, "luc": lucidita, "ore": ore, "inv": inv, "bag": bag_eq, "eq": eq, "map": map, "mark": mark, "time": time, "notes": notes, "v": 1}
	var tmp := SAVE + ".tmp"
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	if fa == null: return
	fa.store_string(JSON.stringify(d))
	fa.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE))

func has_save() -> bool:
	return not peek_save().is_empty()

## Se il file vero manca o è rovinato si prova la copia .tmp: su Windows il vecchio file viene cancellato prima di
## rinominare la copia nuova, e un PC che si spegne proprio in quell'istante lascerebbe solo la copia.
func peek_save() -> Dictionary:
	for p in [SAVE, SAVE + ".tmp"]:
		if not FileAccess.file_exists(p): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and d.has("map"): return d
	return {}

func load_game() -> bool:
	var d := peek_save()
	if d.is_empty(): return false
	f = {}
	for k in d.f: f[k] = int(d.f[k])
	hp = int(d.hp); maxhp = int(d.maxhp); grado = int(d.grado); lucidita = int(d.luc); ore = int(d.ore)
	inv = d.inv
	bag_eq = d.bag
	eq = d.eq
	notes = d.get("notes", [])
	map = d.map
	mark = d.mark
	time = float(d.time)
	has_game = true
	return true

func load_cfg() -> void:
	if FileAccess.file_exists(CFG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CFG))
		if d is Dictionary:
			for k in d:
				if cfg.has(k): cfg[k] = d[k]
	if not cfg.tasti is Dictionary: cfg.tasti = {}
	if not str(cfg.lingua) in ["it", "en"]: cfg.lingua = "it"
	carica_lingua()
	applica_tasti()
	apply_cfg.call_deferred()

func save_cfg() -> void:
	var fa := FileAccess.open(CFG, FileAccess.WRITE)
	if fa: fa.store_string(JSON.stringify(cfg))

var _finestra_fatta := false
func apply_cfg() -> void:
	Snd.apply()
	if DisplayServer.get_name() == "headless": return
	var era := DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED)
	# in finestra: la più grande che entra nello schermo, a multiplo intero di 480×270 (al massimo 3 volte), e in mezzo
	if not cfg.full and (not _finestra_fatta or era != DisplayServer.WINDOW_MODE_WINDOWED): _adatta_finestra()
	_finestra_fatta = true
	if not get_tree().root.size_changed.is_connected(_scala): get_tree().root.size_changed.connect(_scala)
	_scala()

func _adatta_finestra() -> void:
	var u := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var k := clampi(mini((u.size.x - 16) / 480, (u.size.y - 48) / 270), 1, 3)
	var sz := Vector2i(480 * k, 270 * k)
	DisplayServer.window_set_size(sz)
	DisplayServer.window_set_position(u.position + (u.size - sz) / 2)

## Pixel netti: si ingrandisce solo di volte intere (tutti i pixel uguali), purché il gioco riempia almeno l'80% dell'altezza;
## su schermi dove si perderebbe troppo (per esempio 1366×768 a schermo intero) si torna all'ingrandimento libero.
func _scala() -> void:
	var w := get_tree().root
	var s := Vector2(w.size)
	var lib := minf(s.x / 480.0, s.y / 270.0)
	var k := floorf(lib)
	var intero: bool = bool(cfg.get("netti", true)) and k >= 1.0 and k >= lib * 0.8
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if intero else Window.CONTENT_SCALE_STRETCH_FRACTIONAL

func time_str(t := -1.0) -> String:
	if t < 0: t = time
	return "%d:%02d" % [int(t) / 3600, int(t) / 60 % 60]
