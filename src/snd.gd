extends Node
## Musica con dissolvenza incrociata ed effetti sonori.

var mus: Array[AudioStreamPlayer] = []
var cur := 0
var now := ""
var pool: Array[AudioStreamPlayer] = []
var cache := {}
var pi := 0
var duck := 1.0
var ambp: AudioStreamPlayer
var ambn := ""
var tws: Array = [null, null]   # dissolvenza in corso per ciascun lettore
var ambt: Tween

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		add_child(p)
		mus.append(p)
	ambp = AudioStreamPlayer.new()
	add_child(ambp)
	for i in 16:   # con i passi servono più voci, se no i suoni lunghi si troncano
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func apply() -> void:
	if now != "": mus[cur].volume_db = _vol()

func _vol() -> float:
	return linear_to_db(maxf(0.0001, float(G.cfg.mus) * 0.75 * duck))

func music(name: String, fade := 0.8) -> void:
	if name == now: return
	now = name
	var old := mus[cur]
	if tws[cur]: tws[cur].kill()
	var tw := create_tween()
	tws[cur] = tw
	tw.tween_property(old, "volume_db", -60.0, fade)
	tw.tween_callback(old.stop)
	cur = 1 - cur
	if tws[cur]: tws[cur].kill()
	mus[cur].stop()
	if name == "" or name == "silenzio": return
	var st: AudioStream = strati() if name == "andrea" else _wav("res://assets/music/%s.wav" % name)
	if st == null: return
	var p := mus[cur]
	p.stream = st
	p.pitch_scale = 1.0
	p.volume_db = -50.0
	p.play()
	tws[cur] = create_tween()
	tws[cur].tween_property(p, "volume_db", _vol(), fade * 0.7)

func _wav(path: String) -> AudioStreamWAV:
	if not ResourceLoader.exists(path): return null
	var st: AudioStreamWAV = load(path)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate)
	return st

## La canzone di Andrea: la base più uno strato per ogni persona liberata, tutti a tempo (stessa durata).
const STRATI := {"olmo": "olmo_sveglio", "bruna": "bruna_sveglia", "zeno": "zeno_amico", "greg": "gregorio_amico", "tullia": "tullia_viva"}
func strati() -> AudioStream:
	var list: Array = [_wav("res://assets/music/andrea.wav")]
	for k in STRATI:
		if G.fl(STRATI[k]): list.append(_wav("res://assets/music/andrea_%s.wav" % k))
	list = list.filter(func(s): return s != null)
	if list.is_empty(): return null
	var s := AudioStreamSynchronized.new()
	s.stream_count = list.size()
	for i in list.size(): s.set_sync_stream(i, list[i])
	return s

## Nella risalita dopo una scelta che ha liberato qualcuno si sente solo il suo strato, una volta.
var solo: AudioStreamPlayer
var solo_tw: Tween
func strato_solo(k: String) -> void:
	var st: AudioStreamWAV = _wav("res://assets/music/andrea_%s.wav" % k)
	if st == null: return
	st = st.duplicate()
	st.loop_mode = AudioStreamWAV.LOOP_DISABLED
	if solo == null:
		solo = AudioStreamPlayer.new()
		add_child(solo)
	if solo_tw: solo_tw.kill()
	solo.stream = st
	solo.volume_db = -40.0
	solo.play()
	solo_tw = create_tween()
	solo_tw.tween_property(solo, "volume_db", _vol(), 0.8)
	solo_tw.tween_interval(3.6)
	solo_tw.tween_property(solo, "volume_db", -60.0, 2.6)
	solo_tw.tween_callback(solo.stop)

func amb(name: String) -> void:
	if name == ambn: return
	ambn = name
	if ambt: ambt.kill()
	var tw := create_tween()
	ambt = tw
	tw.tween_property(ambp, "volume_db", -60.0, 0.4)
	if name == "":
		tw.tween_callback(ambp.stop)
		return
	tw.tween_callback(func():
		var st: AudioStreamWAV = load("res://assets/amb/%s.wav" % name)
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = int(st.get_length() * st.mix_rate)
		ambp.stream = st
		ambp.play())
	tw.tween_property(ambp, "volume_db", linear_to_db(maxf(0.0001, float(G.cfg.sfx) * 0.5)), 0.8)

func pitch(v: float, t := 0.5) -> void:
	create_tween().tween_property(mus[cur], "pitch_scale", v, t)

## Gli effetti che si sentono spesso cambiano un poco di tono ogni volta, così in tre ore non stancano.
## Hanno un generatore di numeri casuali loro: quello comune lo usano i test e gli scontri, e non deve cambiare.
const VARIA := ["danno", "colpo", "nemico", "muovi", "palpebra", "apri", "botto", "battito", "oggetto", "porta", "passo_legno", "passo_erba", "passo_sabbia", "passo_duro", "passo_vetro"]
var rng := RandomNumberGenerator.new()
func sfx(name: String, pitch_v := 1.0, vol := 1.0) -> void:
	if not cache.has(name):
		var path := "res://assets/sfx/%s.wav" % name
		cache[name] = load(path) if ResourceLoader.exists(path) else null
	if cache[name] == null: return
	var p := pool[pi]
	pi = (pi + 1) % pool.size()
	p.stream = cache[name]
	p.pitch_scale = pitch_v * (rng.randf_range(0.95, 1.05) if name in VARIA else 1.0)
	p.volume_db = linear_to_db(maxf(0.0001, float(G.cfg.sfx) * vol))
	p.play()
