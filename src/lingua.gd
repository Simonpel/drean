extends RefCounted
## Le lingue. Il gioco è scritto in italiano (data/script, data/enemies.gd, le scritte nel codice): quello resta l'unico
## testo «vero», con tutta la logica. Per l'inglese c'è un dizionario italiano -> inglese (G.TR), usato solo a schermo:
## i salvataggi, i flag e le note restano in italiano e valgono in tutte e due le lingue.
##   data/lang/en/<file della storia>.txt  le stesse etichette (:: nome) con le frasi tradotte, una per riga, nello stesso
##       ordine in cui compaiono in italiano (battute, narrazione, domande, risposte, title, sogno, nota, credits).
##       Se in un'etichetta il numero di righe non torna, quell'etichetta resta in italiano (la prova `lingua` lo dice).
##   data/lang/en/nemici.txt  :: id del nemico, poi le sue frasi nell'ordine di voci_nemico().
##   data/lang/en/voci.txt    tutto il resto (menu, oggetti, nomi, posti, nuvolette) come «italiano = inglese».
## Frasi senza lettere ("...", "·") non si traducono.

const LINGUE := ["it", "en"]
const NOMI := {"it": "Italiano", "en": "English"}
const CHARS = preload("res://src/dialogue.gd").CHARS

static var _re: RegEx

static func ha_lettere(s: String) -> bool:
	if _re == null:
		_re = RegEx.new()
		_re.compile("[A-Za-zÀ-ÿ]")
	return _re.search(s) != null

## Le frasi da tradurre in una riga di script, nell'ordine.
static func voci_riga(l: String) -> Array:
	l = l.strip_edges()
	var out: Array = []
	if l == "" or l.begins_with("//") or l.begins_with("::") or l in ["--", "~~", "=="]: return out
	if l.begins_with("->"): return out
	if l.begins_with("- "): out.append(l.substr(2))
	elif l.begins_with("?"):
		var p := l.substr(1).strip_edges()
		var k := p.find(":")
		if k > 0 and CHARS.has(p.substr(0, k)): p = p.substr(k + 1).strip_edges()
		out.append(p)
	elif l.begins_with(">"):
		var o := l.substr(1).strip_edges()
		var a := o.rfind("->")
		var txt := o.substr(0, a).strip_edges() if a >= 0 else o
		if txt.begins_with("["): txt = txt.substr(txt.find("]") + 1).strip_edges()
		out.append(txt)
	else:
		var c := l.find(":")
		var sp := l.find(" ")
		if c > 0 and (sp < 0 or c < sp) and CHARS.has(l.substr(0, c)):
			out.append(l.substr(c + 1).strip_edges())
		else:
			var cmd := l if sp < 0 else l.substr(0, sp)
			var a := "" if sp < 0 else l.substr(sp + 1).strip_edges()
			match cmd:
				"if":
					var ar := a.find("->")
					var pi := a.find("|")
					if pi >= 0 and (ar < 0 or pi < ar): out.append_array(voci_riga(a.substr(pi + 1)))
				"title", "credits":
					for q in a.split("|"): out.append(q.strip_edges())
				"sogno":
					var pz := a.split("|")
					for i in range(1, pz.size()): out.append(pz[i].strip_edges())
				"nota": out.append(a)
	return out.filter(func(s): return ha_lettere(s))

## Etichetta -> frasi italiane, nell'ordine (per un file della storia).
static func voci_script(src: String) -> Dictionary:
	var d := {}
	var cur := ""
	for raw in src.split("\n"):
		var l := raw.strip_edges()
		if l.begins_with("::"):
			cur = l.substr(2).strip_edges()
			d[cur] = []
		elif cur != "":
			d[cur].append_array(voci_riga(l))
	return d

## Una battuta di scontro: "[cond] - testo" o "chi: testo" -> il testo.
static func _battuta(l: String) -> String:
	if l.begins_with("[") and l.find("]") > 0: l = l.substr(l.find("]") + 1).strip_edges()
	l = l.trim_prefix("- ")
	var k := l.find(":")
	if k > 0 and CHARS.has(l.substr(0, k)): l = l.substr(k + 1).strip_edges()
	return l

static func _uno_o_lista(v, out: Array) -> void:
	if v is Array:
		for s in v: out.append(str(s))
	elif v is String: out.append(v)

static func _parole(pats: Array, out: Array) -> void:
	for p in pats:
		for parte in str(p).split(" + "):
			var i := parte.find("ws=")
			if i < 0: continue
			var w := parte.substr(i + 3)
			if w.find(",") >= 0: w = w.substr(0, w.find(","))
			for q in w.split("|"): out.append(q.replace("+", " "))

## Le frasi di un nemico, sempre nello stesso ordine.
static func voci_nemico(E: Dictionary) -> Array:
	var out: Array = []
	for k in ["n", "intro", "check", "uno"]:
		if E.has(k): out.append(E[k])
	for m in E.get("moods", []): _uno_o_lista(m[0], out)
	var acts: Dictionary = E.get("acts", {})
	for k in acts:
		out.append(acts[k][0])
		_uno_o_lista(acts[k][1], out)
		_uno_o_lista(acts[k][2], out)
	_uno_o_lista(E.get("lines", []), out)
	for l in E.get("pre", []): out.append(_battuta(l))
	_parole(E.get("pats", []), out)
	for ph in E.get("phases", []):
		var d: Dictionary = ph[1]
		for l in d.get("say", []): out.append(_battuta(l))
		_uno_o_lista(d.get("lines", []), out)
		_parole(d.get("pats", []), out)
		for x in d.get("extra", []):
			out.append(x[1])
			for l in x[4]: out.append(_battuta(l))
	for l in E.get("wake", []): out.append(_battuta(l))
	for l in E.get("kill", []): out.append(_battuta(l))
	return out.filter(func(s): return ha_lettere(s))

## Un file tradotto: :: etichetta, poi una riga per frase.
static func leggi_sezioni(path: String) -> Dictionary:
	var d := {}
	if not FileAccess.file_exists(path): return d
	var cur := ""
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var l := raw.strip_edges()
		if l == "" or l.begins_with("//"): continue
		if l.begins_with("::"):
			cur = l.substr(2).strip_edges()
			if not d.has(cur): d[cur] = []
		elif cur != "": d[cur].append(l)
	return d

## Costruisce il dizionario della lingua. Ritorna {tr, errori, mancano, fatte, totali}.
static func costruisci(lang: String) -> Dictionary:
	var r := {"tr": {}, "errori": [], "mancano": [], "fatte": 0, "totali": 0}
	if lang == "it": return r
	var base := "res://data/lang/%s/" % lang
	var tr: Dictionary = r.tr
	# ogni frase si cerca prima col suo contesto (etichetta, o "e:" + nemico), poi da sola: la stessa frase italiana
	# («Dorme.», «Come?») può volere due traduzioni in due posti diversi
	var metti := func(it: String, en: String, ctx: String) -> void:
		var k := ctx + "|" + it
		if tr.has(k) and tr[k] != en:
			r.errori.append("%s: «%s» tradotta in due modi nella stessa etichetta («%s» / «%s»)" % [ctx, it, tr[k], en])
		tr[k] = en
		if not tr.has(it): tr[it] = en
	# la storia
	var dir := "res://data/script"
	for fn in DirAccess.get_files_at(dir):
		if not fn.ends_with(".txt"): continue
		var itv := voci_script(FileAccess.get_file_as_string(dir + "/" + fn))
		var env := leggi_sezioni(base + fn)
		for lab in itv:
			var a: Array = itv[lab]
			if a.is_empty(): continue
			r.totali += a.size()
			if not env.has(lab):
				r.mancano.append("%s :: %s (%d)" % [fn, lab, a.size()])
				continue
			var b: Array = env[lab]
			if b.size() != a.size():
				r.errori.append("%s :: %s: %d frasi in italiano, %d tradotte" % [fn, lab, a.size(), b.size()])
				continue
			for i in a.size(): metti.call(a[i], b[i], lab)
			r.fatte += a.size()
		for lab in env:
			if not itv.has(lab): r.errori.append("%s :: %s: etichetta che in italiano non c'è" % [fn, lab])
	# i nemici
	var data: Dictionary = load("res://data/enemies.gd").DATA
	var en_n := leggi_sezioni(base + "nemici.txt")
	for id in data:
		var a := voci_nemico(data[id])
		r.totali += a.size()
		if not en_n.has(id):
			r.mancano.append("nemici :: %s (%d)" % [id, a.size()])
			continue
		var b: Array = en_n[id]
		if b.size() != a.size():
			r.errori.append("nemici :: %s: %d frasi in italiano, %d tradotte" % [id, a.size(), b.size()])
			continue
		for i in a.size(): metti.call(a[i], b[i], "e:" + id)
		r.fatte += a.size()
	# tutto il resto: queste valgono più delle frasi della storia quando si cerca senza contesto (menu, nuvolette)
	var pv := base + "voci.txt"
	var viste := {}
	if FileAccess.file_exists(pv):
		for raw in FileAccess.get_file_as_string(pv).split("\n"):
			var l := raw.strip_edges()
			if l == "" or l.begins_with("//") or l.begins_with("::"): continue
			var k := l.find(" = ")
			if k < 0:
				r.errori.append("voci.txt: riga senza « = »: " + l)
				continue
			var it := l.substr(0, k).strip_edges()
			if viste.has(it): r.errori.append("voci.txt: «%s» c'è due volte" % it)
			viste[it] = true
			tr[it] = l.substr(k + 3).strip_edges()
	return r

## Per chi traduce: tutte le frasi italiane, divise come devono esserlo i file tradotti (solo nella prova `lingua`).
static func modello(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var dir := "res://data/script"
	for fn in DirAccess.get_files_at(dir):
		if not fn.ends_with(".txt"): continue
		var itv := voci_script(FileAccess.get_file_as_string(dir + "/" + fn))
		var s := ""
		for lab in itv:
			if itv[lab].is_empty(): continue
			s += ":: %s\n" % lab
			for v in itv[lab]: s += v + "\n"
		var f := FileAccess.open(cartella.path_join(fn), FileAccess.WRITE)
		f.store_string(s)
	var data: Dictionary = load("res://data/enemies.gd").DATA
	var s2 := ""
	for id in data:
		s2 += ":: %s\n" % id
		for v in voci_nemico(data[id]): s2 += v + "\n"
	var f2 := FileAccess.open(cartella.path_join("nemici.txt"), FileAccess.WRITE)
	f2.store_string(s2)
