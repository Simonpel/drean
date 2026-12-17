extends Node2D
## Un boss a pezzi (disegnato da tools/art_boss.mjs): legge assets/boss/<id>.json e anima le parti.
## Vive dentro un SubViewport di battle.gd: la sua immagine diventa la texture dello sprite del nemico,
## così lampo, dissolvenza, grigio e ondeggiamento (sogno.gdshader) valgono anche qui.
## Animazioni (chiave "a"): fermo, respira (su e giù), segue (va dietro a un'altra parte, "p"),
## dondola, ruota (attorno a un perno px,py), gira (rotazione continua), guarda (va verso l'iride).
## Fotogrammi (chiave "fa"): occhi (batte le palpebre), bocca (quando parla), ciclo (fps), colpo (quando attacca),
## gancio (li sceglie lo scontro: battle.rig_frame). "fase2": dalla terza fase un altro fotogramma di base.
## "vis": "fase>=N" la parte c'è solo da quella fase. "disegna": lo scontro ci disegna sopra (regole.gd, rig_draw).

var J := {}
var tex := {}
var B = null
var t := 0.0
var blink := 0.0
var blink_t := 3.0
var colpo := 0.0
var off := {}

func setup(id: String, battle) -> bool:
	B = battle
	J = {}
	tex = {}
	var p := "res://assets/boss/%s.json" % id
	if not FileAccess.file_exists(p): return false
	J = JSON.parse_string(FileAccess.get_file_as_string(p))
	for q in J.parts:
		for f in q.f: tex[f] = load("res://assets/boss/%s.png" % f)
	t = 0.0
	blink = 0.0
	blink_t = randf_range(1.5, 3.0)
	colpo = 0.0
	return true

## Il respiro del corpo (la prima parte che «respira»): 1 quando è giù del tutto, cioè quando ha appena buttato fuori l'aria.
func respiro() -> float:
	for q in J.get("parts", []):
		if q.get("a", "") == "respira": return sin(t * float(q.get("sp", 1.0)) + float(q.get("ph", 0.0)))
	return 0.0

## Dove ha la bocca, in pixel dentro il disegno (chi non ce l'ha: in alto, al centro).
func bocca() -> Vector2:
	for q in J.get("parts", []):
		if q.n == "bocca": return Vector2(q.x, q.y) + off.get("bocca", Vector2.ZERO) + Vector2(5, 3)
	return Vector2(float(J.get("w", 0)) / 2.0, float(J.get("h", 0)) * 0.35)

func size() -> Vector2i:
	return Vector2i(int(J.w), int(J.h))

func _process(dt: float) -> void:
	if J.is_empty() or not B.visible: return
	t += dt
	colpo = maxf(0.0, colpo - dt)
	blink = maxf(0.0, blink - dt)
	blink_t -= dt
	if blink_t <= 0.0:
		blink = 0.13
		blink_t = randf_range(2.4, 5.0)
	queue_redraw()

func _draw() -> void:
	if J.is_empty(): return
	off.clear()
	for q in J.parts:
		var o := Vector2.ZERO
		var rot := 0.0
		var sp := float(q.get("sp", 1.0))
		var ph := float(q.get("ph", 0.0))
		var amp := float(q.get("amp", 1.0))
		match q.get("a", "fermo"):
			"respira": o.y = roundf(sin(t * sp + ph) * amp)
			"segue":
				o = off.get(q.get("p", ""), Vector2.ZERO)
				if q.has("amp"): o.y += roundf(sin(t * sp + ph) * amp)
			"dondola":
				o = off.get(q.get("p", "corpo"), Vector2.ZERO)
				o += Vector2(roundf(sin(t * sp + ph) * amp), roundf(sin(t * sp * 2.0 + ph) * float(q.get("dy", 0))))
			"ruota":
				o = off.get(q.get("p", "corpo"), Vector2.ZERO)
				rot = deg_to_rad(sin(t * sp + ph) * float(q.get("deg", 3)))
				if q.get("fa", "") == "colpo" and colpo > 0.0: rot -= deg_to_rad(6.0 * colpo / 0.4)
			"gira": rot = t * sp
			"guarda": o = off.get(q.get("p", ""), Vector2.ZERO) + B.reg.guarda(float(q.get("rx", 10)), float(q.get("ry", 6)))
		off[q.n] = o
		if q.has("vis") and not _vis(q.vis): continue
		var tx: Texture2D = tex[q.f[mini(_frame(q), q.f.size() - 1)]]
		var pos := Vector2(q.x, q.y) + o
		if rot != 0.0:
			var pv := Vector2(q.get("px", 0), q.get("py", 0))
			draw_set_transform(pos + pv, rot)
			draw_texture(tx, -pv)
			draw_set_transform(Vector2.ZERO)
		else: draw_texture(tx, pos)
		if q.has("disegna"): B.reg.rig_draw(self, q.disegna, o)

func _vis(v: String) -> bool:
	if v.begins_with("fase>="): return B.phase >= int(v.substr(6))
	return true

func _frame(q: Dictionary) -> int:
	var n: int = q.f.size()
	if q.has("gancio"):
		var g: int = B.reg.frame(q.gancio)
		if g >= 0: return mini(g, n - 1)
	var base := 0
	if q.has("fase2") and B.phase >= 2: base = int(q.fase2)
	match q.get("fa", ""):
		"occhi": return 1 if blink > 0.0 else base
		"bocca": return (int(t * 9.0) % 2) if B.reg.parla() else 0
		"ciclo": return int(t * float(q.get("fps", 4))) % n
		"colpo": return 1 if colpo > 0.0 else 0
	return mini(base, n - 1)
