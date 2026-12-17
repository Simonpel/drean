# Riprese e cartelli del trailer di DREAN, da montare in DaVinci Resolve (vedi tools/trailer.gd e CONTESTO.md, 6d).
#   powershell -ExecutionPolicy Bypass -File tools\trailer.ps1            tutte le riprese e i cartelli
#   powershell -ExecutionPolicy Bypass -File tools\trailer.ps1 ponte      una ripresa sola (o: cartelli)
# Ogni ripresa: Godot gira il gioco vero a 480x270 (PNG + WAV), ffmpeg la chiude in build\trailer\riprese\<nome>.mov
# (ProRes 4444 a 480x270, senza sottocampionare i colori, con l'audio del gioco). Resolve la ingrandisce 8 volte senza sfumare.
param([string]$nome = "tutte")
$g = "$env:USERPROFILE\Desktop\Godot\Godot_v4.5.1-stable_win64_console.exe"
$root = Split-Path $PSScriptRoot -Parent
$tmp = Join-Path $env:TEMP "drean_trailer"
$out = Join-Path $root "build\trailer\riprese"
New-Item -ItemType Directory -Force $out | Out-Null
$tutte = @("orologio", "spot", "ufficio", "discesa", "domenica", "mare", "mercato", "archivio", "bianco", "nessuno", "ponte", "muro", "clara", "sveglia", "b_guardamare", "b_banco", "b_prof", "b_fermo", "b_quiete", "b_brace", "b_norden", "b_sonno", "stanza", "nucleo", "tetto", "titolo", "coda")
if ($nome -eq "tutte") { $lista = $tutte + @("cartelli") } else { $lista = @($nome) }
foreach ($n in $lista) {
	if ($n -eq "cartelli") {
		$c = Join-Path $root "build\trailer\cartelli"
		& $g --path $root --quit-after 600 -- "--debug=cartelli:$($c.Replace(':', '|'))" *> (Join-Path $env:TEMP "drean_cartelli.txt")
		Write-Host "cartelli:" @(Get-ChildItem $c -Filter *.png -ErrorAction SilentlyContinue).Count
		continue
	}
	$dir = Join-Path $tmp $n
	if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
	New-Item -ItemType Directory -Force $dir | Out-Null
	& $g --path $root --fixed-fps 30 --quit-after 3000 --write-movie (Join-Path $dir "$n.png") -- "--debug=trailer:$n" *> (Join-Path $dir "gira.txt")
	$js = Join-Path $dir "$n.json"
	if (-not (Test-Path $js)) { Write-Host "$n : ERRORE, vedi $dir\gira.txt"; continue }
	$m = Get-Content $js | ConvertFrom-Json
	$f0 = [int]$m.f0
	$ss = ($f0 / 30.0).ToString("0.000", [cultureinfo]::InvariantCulture)
	$mov = Join-Path $out "$n.mov"
	& ffmpeg -y -loglevel error -framerate 30 -start_number $f0 -i (Join-Path $dir "$n%08d.png") -ss $ss -i (Join-Path $dir "$n.wav") `
		-map 0:v -map 1:a -c:v prores_ks -profile:v 4 -pix_fmt yuva444p10le -vendor apl0 `
		-vf "scale=out_color_matrix=bt709:out_range=tv" -color_primaries bt709 -color_trc bt709 -colorspace bt709 `
		-c:a pcm_s16le -ar 48000 -shortest $mov
	Write-Host ("{0} : {1} fotogrammi ({2:0.0} s)" -f $n, $m.n, ($m.n / 30.0))
	Remove-Item (Join-Path $dir "*.png")
}

