# La versione di DREAN per il browser (demo per i giudici, itch.io, GitHub Pages).
#   powershell -ExecutionPolicy Bypass -File tools\web.ps1
# Lavora su una copia in %TEMP%: il gioco e l'.exe non cambiano. Esce build\web\ (index.html e gli altri file) e build\DREAN_web.zip.
# Nella copia: inglese di base (dalle opzioni si torna all'italiano), niente voce «Esci», nomi dei tasti senza la funzione che nel browser non c'e'.
$ErrorActionPreference = "Stop"
$g = "$env:USERPROFILE\Desktop\Godot\Godot_v4.5.1-stable_win64_console.exe"
$root = Split-Path $PSScriptRoot -Parent
$tmp = Join-Path $env:TEMP ("drean_web_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
$out = Join-Path $root "build\web"
New-Item -ItemType Directory -Force $tmp, $out | Out-Null
foreach ($n in "assets", "data", "src", "project.godot") { Copy-Item (Join-Path $root $n) $tmp -Recurse }
$utf = New-Object System.Text.UTF8Encoding($false)
function Edit-Testo($file, $a, $b) {
	$p = Join-Path $tmp $file
	$s = [IO.File]::ReadAllText($p, $utf)
	if (-not $s.Contains($a)) { throw "Non trovo in ${file}: $a" }
	[IO.File]::WriteAllText($p, $s.Replace($a, $b), $utf)
}
Edit-Testo "src\g.gd" '"lingua": "it"}' '"lingua": "en"}'
Edit-Testo "src\g.gd" 'if DisplayServer.get_name() != "headless" else pk)' 'if not DisplayServer.get_name() in ["headless", "web"] else pk)'
Edit-Testo "src\menu.gd" 'items.append(["Esci", "quit"])' 'pass'
$preset = @'
[preset.0]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.txt,*.json"
exclude_filter=""
export_path=""
script_export_mode=2

[preset.0.options]

variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/export_icon=true
'@
[IO.File]::WriteAllText((Join-Path $tmp "export_presets.cfg"), $preset, $utf)
$ErrorActionPreference = "Continue"
& $g --headless --path $tmp --import *> (Join-Path $tmp "import.log")
& $g --headless --path $tmp --export-release Web (Join-Path $out "index.html") *> (Join-Path $tmp "export.log")
if ($LASTEXITCODE -ne 0) { Write-Host "ERRORE: vedi $tmp\export.log"; exit 1 }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath (Join-Path $root "build\DREAN_web.zip") -Force
Write-Host ("build\web: {0} file; DREAN_web.zip: {1:0.0} MB" -f @(Get-ChildItem $out -File).Count, ((Get-Item (Join-Path $root "build\DREAN_web.zip")).Length / 1MB))
