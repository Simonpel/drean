# Video verticali di DREAN per i social (1080x1920): gira il gioco vero e lo monta (vedi tools/clip.gd e CONTESTO.md, 6c).
#   powershell -ExecutionPolicy Bypass -File tools\clip.ps1 spot        (oppure: occhi, stacco, cartello, tutti)
# Il risultato va in build\clip\DREAN_<nome>.avi. I fotogrammi di lavoro stanno in %TEMP%\drean_clip e vengono cancellati.
param([string]$nome = "tutti")
$g = "$env:USERPROFILE\Desktop\Godot\Godot_v4.5.1-stable_win64_console.exe"
$root = Split-Path $PSScriptRoot -Parent
$tmp = Join-Path $env:TEMP "drean_clip"
$out = Join-Path $root "build\clip"
New-Item -ItemType Directory -Force $out | Out-Null
if ($nome -eq "tutti") { $lista = @("spot", "occhi", "stacco", "cartello") } else { $lista = @($nome) }
foreach ($n in $lista) {
	$dir = Join-Path $tmp $n
	if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
	New-Item -ItemType Directory -Force $dir | Out-Null
	Write-Host "$n : ripresa del gioco..."
	& $g --path $root --fixed-fps 30 --write-movie (Join-Path $dir "$n.png") -- "--debug=clip:$n" *> (Join-Path $dir "gira.txt")
	Write-Host "$n : montaggio verticale..."
	$d = $dir.Replace(":", "|")
	$f = (Join-Path $out "DREAN_$n.avi").Replace(":", "|")
	& $g --path $root -- "--debug=verticale:${n}:${d}:${f}" *> (Join-Path $dir "monta.txt")
	Get-Content (Join-Path $dir "monta.txt") | Select-String "scritto|ERRORE"
	Remove-Item (Join-Path $dir "*.png")
}
