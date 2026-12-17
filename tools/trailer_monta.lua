-- Montaggio del trailer di DREAN in DaVinci Resolve (vedi CONTESTO.md, §6d).
-- Si lancia dalla console di Resolve (Spazio lavoro > Terminale, Lua): la console non legge file, quindi si incolla
-- in una riga sola quello che stampa  node tools/trailer_riga.mjs  (lo copia anche negli appunti).
-- Crea (o rifà da capo) il progetto «DREAN trailer»: timeline 3840x2160 a 30 fps, il gioco 480x270 ingrandito 8 volte
-- senza sfumare (Nearest Neighbor), cartelli col font del gioco, musica del trailer, dissolvenze e volumi; poi esporta
-- build\trailer\DREAN_trailer.mp4 (H.264). Le riprese le fa tools\trailer.ps1, la musica tools\trailer_musica.mjs.
-- Ogni stacco: { traccia, file, inizio nel trailer (s), durata (s), da dove nella ripresa (s), volume (dB) }.

local BASE = [[C:\path\to\drean\build\trailer\]]
local NOME = "DREAN trailer"
local FPS = 30
local ESPORTA = false

local function L(...)
	local t = {}
	for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
	local s = table.concat(t, " ")
	print(s)
end

-- ------------------------------------------------------------------ la lista degli stacchi
local B = 2.5   -- una battuta della musica (96 battiti)
local V = {
	-- I. LA VEGLIA
	{1, "orologio", 0.0, 3.75, 0.8, -6},
	{1, "spot", 3.75, 5.0, 29.9, -2},             -- Ivo a letto: «Quattro e diciassette.»
	{1, "spot", 8.75, 2.5, 4.0, -3},              -- «Ancora sveglio?»
	{1, "spot", 11.25, 2.5, 10.2, -3},            -- «Dormi. E nel sogno sei sveglio.»
	{1, "spot", 13.75, 1.25, 24.6, -3},           -- «Ve lo diamo noi.»
	{2, "trentun", 15.0, 2.5},
	{1, "ufficio", 17.5, 3.75, 0.6, 0},           -- «Capita di dimenticarsi. Fa parte del benessere.»
	{2, "domande", 21.25, 2.5},
	{1, "discesa", 23.75, 6.25, 6.5, -1},         -- la discesa nel sogno, «I · Domenica»
	-- II. IL SOGNO
	{1, "domenica", 30.0, 2.5, 0.6, -9},
	{1, "mare", 32.5, 2.5, 0.6, -9},
	{1, "mercato", 35.0, 2.5, 0.6, -9},
	{1, "nessuno", 37.5, 7.75, 2.4, 0},            -- «C'è un buco.» «A me non risulta.»
	{1, "ponte", 45.25, 4.75, 0.0, -2},             -- a occhi chiusi il ponte c'è
	{2, "guardato", 50.0, 2.5},
	{1, "muro", 52.5, 5.0, 0.0, -7},
	{1, "clara", 57.5, 2.5, 0.5, -7},
	{2, "male", 60.0, 2.5},
	{1, "sveglia", 62.5, 5.0, 2.5, -4},
	-- III. TUTTO IL RESTO, sempre più fitto
	{1, "b_guardamare", 67.5, 1.25, 1.0, -12},
	{1, "b_banco", 68.75, 1.25, 1.0, -12},
	{1, "archivio", 70.0, 1.25, 1.5, -12},
	{1, "b_prof", 71.25, 1.25, 1.0, -12},
	{1, "b_fermo", 72.5, 1.25, 1.0, -12},
	{1, "bianco", 73.75, 1.25, 1.5, -12},
	{1, "b_quiete", 75.0, 0.625, 1.5, -12},
	{1, "b_brace", 75.625, 0.625, 1.5, -12},
	{1, "b_norden", 76.25, 0.625, 1.5, -12},
	{1, "b_sonno", 76.875, 0.625, 1.5, -12},
	{1, "nucleo", 77.5, 1.25, 1.0, -12},
	{1, "stanza", 78.75, 1.25, 1.0, -12},
	-- il colpo, poi il tetto sotto la pioggia
	{1, "tetto", 80.0, 15.0, 0.5, -1},            -- Brace: «Guarda giù.» ... «Io ti aspetto in fondo.»
	-- il titolo e la coda
	{1, "titolo", 95.0, 9.0, 0.5, -30},
	{3, "credito", 96.5, 7.5},
	{4, "presto", 98.0, 6.0},
	{1, "coda", 104.5, 4.0, 0.3, 0},              -- «Io non sono nessuno, eh. Non dia retta a me.»
}
-- «EARLY FOOTAGE» in basso a sinistra sopra le riprese di gioco (non sui cartelli né sul titolo)
local EARLY = { {3.75, 15.0}, {17.5, 21.25}, {23.75, 50.0}, {52.5, 60.0}, {62.5, 95.0} }
-- dissolvenze: { quale stacco (indice in V), "start"/"end", fotogrammi }
local DISS = { {1, "end", 12, "center"}, {33, "end", 24, "left"} }
local FINE = 108.5

-- ------------------------------------------------------------------ progetto
local pm = resolve:GetProjectManager()
pm:SaveProject()   -- salva il progetto aperto prima di cambiare
local prj = pm:LoadProject(NOME)
local nuovo = false
if not prj then
	prj = pm:CreateProject(NOME)
	nuovo = true
end
if not prj then L("ERRORE: non riesco a creare il progetto") return end
L("progetto", NOME, nuovo and "(nuovo)" or "(rifatto)")
local mp = prj:GetMediaPool()
-- da capo: via le timeline e i file di prima
local tls = {}
for i = 1, prj:GetTimelineCount() do tls[#tls + 1] = prj:GetTimelineByIndex(i) end
if #tls > 0 then mp:DeleteTimelines(tls) end
local root = mp:GetRootFolder()
local vecchi = root:GetClipList()
if vecchi and #vecchi > 0 then mp:DeleteClips(vecchi) end
L("impostazioni:",
	prj:SetSetting("timelineFrameRate", "30"),
	prj:SetSetting("timelinePlaybackFrameRate", "30"),
	prj:SetSetting("timelineResolutionWidth", "3840"),
	prj:SetSetting("timelineResolutionHeight", "2160"),
	prj:SetSetting("timelineOutputResolutionWidth", "3840"),
	prj:SetSetting("timelineOutputResolutionHeight", "2160"),
	prj:SetSetting("timelineSampleRate", "48000"))
L("fps", prj:GetSetting("timelineFrameRate"), "misura", prj:GetSetting("timelineResolutionWidth"), prj:GetSetting("timelineResolutionHeight"))

-- ------------------------------------------------------------------ file
local clip = {}
local function importa(nome, file)
	if clip[nome] then return clip[nome] end
	local it = mp:ImportMedia({ file })
	if not it or not it[1] then L("ERRORE: non importato", file) return nil end
	clip[nome] = it[1]
	return it[1]
end
for _, s in ipairs(V) do
	if s[1] == 1 then importa(s[2], BASE .. "riprese\\" .. s[2] .. ".mov")
	else importa(s[2], BASE .. "cartelli\\" .. s[2] .. ".png") end
end
importa("early", BASE .. "cartelli\\early.png")
importa("musica", BASE .. "music\\trailer_musica.wav")
local n = 0
for _ in pairs(clip) do n = n + 1 end
L("file importati:", n)

-- ------------------------------------------------------------------ timeline
local tl = mp:CreateEmptyTimeline("DREAN trailer")
prj:SetCurrentTimeline(tl)
for i = 1, 3 do tl:AddTrack("video") end
tl:AddTrack("audio", "stereo")
tl:SetTrackName("video", 1, "Gioco")
tl:SetTrackName("video", 2, "Cartelli")
tl:SetTrackName("video", 3, "Titolo")
tl:SetTrackName("video", 4, "Early footage")
tl:SetTrackName("audio", 1, "Suono del gioco")
tl:SetTrackName("audio", 2, "Musica")
local T0 = tl:GetStartFrame()
local function fr(s) return math.floor(s * FPS + 0.5) end
local NN = resolve.RESIZE_FILTER_NEAREST_NEIGHBOR
L("inizio timeline", T0, "nearest", NN)

local messi = {}
local function metti(i, s)
	local tr, nome, t, d, da = s[1], s[2], s[3], s[4], s[5] or 0
	local it = clip[nome]
	if not it then return end
	local info = { mediaPoolItem = it, trackIndex = tr, recordFrame = T0 + fr(t), startFrame = fr(da), endFrame = fr(da) + fr(t + d) - fr(t) }
	if tr > 1 then info.mediaType = 1 end
	local r = mp:AppendToTimeline({ info })
	if not r or not r[1] then L("ERRORE: non messo", nome, t) return end
	local v = r[1]
	if v:GetDuration() ~= fr(t + d) - fr(t) then v:SetEnd(T0 + fr(t + d)) end
	v:SetProperties({ ResizeFilter = NN })
	messi[i] = v
	return v
end
for i, s in ipairs(V) do metti(i, s) end
for _, e in ipairs(EARLY) do
	local v = metti(0, { 4, "early", e[1], e[2] - e[1] })
end
-- volumi del suono del gioco: gli spezzoni audio stanno nello stesso ordine delle riprese
local au = tl:GetItemListInTrack("audio", 1)
local k = 0
for i, s in ipairs(V) do
	if s[1] == 1 then
		k = k + 1
		if au[k] then au[k]:SetProperties({ AudioVolume = s[6] or 0 }) end
	end
end
L("spezzoni audio del gioco:", #au)
-- la musica sotto tutto
local mu = mp:AppendToTimeline({ { mediaPoolItem = clip["musica"], trackIndex = 2, recordFrame = T0, mediaType = 2, startFrame = 0, endFrame = fr(FINE) } })
L("musica:", mu and mu[1] and mu[1]:GetDuration() or "ERRORE")

-- dissolvenze: i cartelli entrano ed escono dal nero, il titolo sfuma
local function diss(v, pos, n, al)
	if not v then return end
	local tr = v:AddTransition({ type = "Cross Dissolve", category = "simple", position = pos, alignment = al or (pos == "start" and "right" or "left"), duration = n })
	if not tr then L("  (dissolvenza non messa:", v:GetName(), pos, ")") end
end
for i, s in ipairs(V) do
	if s[1] >= 2 then diss(messi[i], "start", 10); diss(messi[i], "end", 10) end
end
for _, d in ipairs(DISS) do diss(messi[d[1]], d[2], d[3], d[4]) end

-- segni sulla timeline, per ritrovare gli atti
tl:AddMarker(fr(0), "Blue", "I. La Veglia", "", 1)
tl:AddMarker(fr(30), "Green", "II. Il sogno", "", 1)
tl:AddMarker(fr(67.5), "Red", "III. Tutto il resto", "", 1)
tl:AddMarker(fr(80), "Purple", "Il tetto", "", 1)
tl:AddMarker(fr(95), "Yellow", "Titolo", "", 1)
pm:SaveProject()
L("timeline:", tl:GetName(), "durata", (tl:GetEndFrame() - T0) / FPS, "s")

-- ------------------------------------------------------------------ esportazione
if ESPORTA then
	local cod = prj:GetRenderCodecs("mp4") or {}
	local scelto
	for desc, key in pairs(cod) do
		L("  codec mp4:", desc, key)
		if not scelto and (tostring(key):find("264") or tostring(desc):find("264")) and not tostring(desc):find("422") then scelto = key end
	end
	L("formato:", prj:SetCurrentRenderFormatAndCodec("mp4", scelto or "H264"), scelto)
	prj:SetCurrentRenderMode(1)
	L("impostazioni di uscita:", prj:SetRenderSettings({
		SelectAllFrames = true, TargetDir = BASE, CustomName = "DREAN_trailer",
		FormatWidth = 3840, FormatHeight = 2160, FrameRate = 30,
		ExportVideo = true, ExportAudio = true, AudioCodec = "aac", AudioSampleRate = 48000,
	}))
	local job = prj:AddRenderJob()
	L("lavoro", job, "parte:", prj:StartRendering({ job }))
end
