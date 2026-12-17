extends Node
## Testo in font bitmap. Marcatori: *accento*  ~onda~  _tremolio_

var tex: Texture2D
var idx := {}
var wid: Array = []
const LH := 13

func _ready() -> void:
	tex = load("res://assets/font.png")
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/font.json"))
	var s: String = d.chars
	for i in s.length(): idx[s[i]] = i
	for w in d.widths: wid.append(int(w))

func cw(c: String) -> int:
	return wid[idx[c]] if idx.has(c) else 5

func width(s: String) -> int:
	var w := 0
	for c in s:
		if c == "*" or c == "~" or c == "_": continue
		w += cw(c)
	return w

## Quanto fermarsi dopo una lettera mentre il testo si scrive: dopo la fine di una frase, un respiro; dopo la virgola, meno.
## c = la lettera appena comparsa, dopo = quella che segue (" " a fine riga). Nei puntini si ferma solo dopo l'ultimo.
func pausa_dopo(c: String, dopo: String) -> float:
	var fine := dopo == "" or dopo == " " or dopo == "»" or dopo == "”" or dopo == "\"" or dopo == "
"
	if c in [".", "?", "!", "…"] and fine: return 0.24
	if c in [",", ";", ":"] and fine: return 0.09
	if c == "—" and fine: return 0.12
	return 0.0

func clean(s: String) -> String:
	return s.replace("*", "").replace("~", "").replace("_", "")

func wrap(s: String, maxw: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if width(t) > maxw and line != "":
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out

## Disegna una riga. n = quanti caratteri mostrare (-1 tutti). Ritorna la x finale.
## mode = [accento, onda, tremolio] viene aggiornato per continuare sulla riga seguente.
func draw(ci: CanvasItem, pos: Vector2, s: String, col := Color.WHITE, n := -1, sc := 1, mode := [false, false, false], acc := Color("ffb45c")) -> float:
	var x := pos.x
	var k := 0
	var t := Time.get_ticks_msec() * 0.001
	for c in s:
		match c:
			"*":
				mode[0] = not mode[0]
				continue
			"~":
				mode[1] = not mode[1]
				continue
			"_":
				mode[2] = not mode[2]
				continue
		if n >= 0 and k >= n: break
		k += 1
		if c != " " and idx.has(c):
			var i: int = idx[c]
			var p := Vector2(x, pos.y)
			if mode[1]: p.y += roundf(sin(t * 5.0 + x * 0.12) * 1.6)
			if mode[2]: p += Vector2(randi() % 2, randi() % 2)
			ci.draw_texture_rect_region(tex, Rect2(p.floor(), Vector2(8, 12) * sc), Rect2(i % 16 * 8, i / 16 * 12, 8, 12), acc if mode[0] else col)
		x += cw(c) * sc
	return x

func center(ci: CanvasItem, pos: Vector2, s: String, col := Color.WHITE, sc := 1, n := -1) -> void:
	draw(ci, pos - Vector2(width(s) * sc / 2.0, 0), s, col, n, sc)

func shadow(ci: CanvasItem, pos: Vector2, s: String, col := Color.WHITE, sc := 1) -> void:
	draw(ci, pos + Vector2(sc, sc), clean(s), Color(0, 0, 0, 0.75 * col.a), -1, sc)
	draw(ci, pos, s, col, -1, sc)
