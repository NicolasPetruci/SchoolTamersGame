## Gera a build de venda do School Tamers e confere o pacote (Story 10.10).
## Uso, na raiz do projeto:
##   powershell -ExecutionPolicy Bypass -File tools/build/build.ps1
##   ... -PackOnly                       só o .pck (não precisa dos modelos)
##   ... -AppId 123456 -DepotId 123457   também prepara os .vdf do SteamPipe
## Nunca apaga nada, e só grava numa pasta que seja dele (ou vazia).
param(
	[string]$Godot = "D:\Softwares\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe",
	[string]$Output = "",
	[switch]$PackOnly,
	[string]$AppId = "",
	[string]$DepotId = ""
)
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

function Stop-Build([string]$Why) {
	Write-Host "BUILD FALHOU: $Why" -ForegroundColor Red
	exit 1
}

## Roda um programa com prazo e devolve a saída inteira (stdout e stderr). O
## código de saída fica em $script:exitCode.
function Invoke-Step([string]$Name, [string]$Program, [string[]]$Arguments, [string]$WorkDir, [int]$TimeoutSec = 600) {
	$log = Join-Path $logs "$Name.txt"
	$quoted = $Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
	$process = Start-Process -FilePath $Program -ArgumentList $quoted -WorkingDirectory $WorkDir -PassThru -NoNewWindow `
		-RedirectStandardOutput $log -RedirectStandardError "$log.err"
	$null = $process.Handle
	if (-not $process.WaitForExit($TimeoutSec * 1000)) {
		& taskkill.exe /T /F /PID $process.Id | Out-Null
		Stop-Build "'$Name' passou de $TimeoutSec s. Log: $log"
	}
	$script:exitCode = $process.ExitCode
	return @(Get-Content $log -Encoding UTF8) + @(Get-Content "$log.err" -Encoding UTF8)
}

function Assert-NoScriptError([string]$Name, $Lines) {
	$bad = @($Lines | Select-String -Pattern "SCRIPT ERROR|Parse Error")
	if ($bad.Count -gt 0) { Stop-Build "'$Name' teve erro de script: $($bad[0]). Logs em $logs" }
}

# --- O que vai ser gerado, e onde ---
if (-not (Test-Path $Godot)) { Stop-Build "Godot não encontrado em '$Godot' (use -Godot)." }
$project = Get-Content (Join-Path $root "project.godot") -Raw -Encoding UTF8
if ($project -notmatch 'config/version="([^"]+)"') { Stop-Build "project.godot sem config/version." }
$version = $Matches[1]
if (-not $Output) { $Output = Join-Path (Split-Path $root -Parent) "builds\$version" }
$Output = [IO.Path]::GetFullPath($Output)
if (($Output.TrimEnd('\') + '\').StartsWith($root.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
	Stop-Build "a saída tem de ficar FORA do repositório: $Output"
}
$marker = Join-Path $Output ".school-tamers-build"
if ((Test-Path $Output) -and -not (Test-Path $marker) -and @(Get-ChildItem $Output -Force).Count -gt 0) {
	Stop-Build "'$Output' já existe, tem arquivos e não foi criada por este script. Escolha outra com -Output."
}

if (-not $PackOnly) {
	$engine = (& $Godot --version | Select-Object -Last 1) -replace '^(\d+(\.\d+)+\.[a-z0-9]+)\..*$', '$1'
	$templates = Join-Path $env:APPDATA "Godot\export_templates\$engine"
	if (-not (Test-Path (Join-Path $templates "windows_release_x86_64.exe"))) {
		Stop-Build ("faltam os modelos de exportação do Godot $engine em '$templates'. " +
			"Instale pelo editor (Editor > Gerenciar Modelos de Exportação) ou rode com -PackOnly.")
	}
}

$game = Join-Path $Output "game"
$logs = Join-Path $Output "logs"
$sandbox = Join-Path $logs ("appdata_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Force $Output, $game, $logs, $sandbox | Out-Null
if (-not (Test-Path $marker)) { New-Item -ItemType File $marker | Out-Null }

# --- Exportar ---
Write-Host "School Tamers $version -> $Output"
$lines = Invoke-Step "import" $Godot @("--headless", "--path", $root, "--import") $root
Assert-NoScriptError "import" $lines
$exe = Join-Path $game "SchoolTamers.exe"
$pck = Join-Path $game "SchoolTamers.pck"
if ($PackOnly) { $mode = "--export-pack"; $target = $pck } else { $mode = "--export-release"; $target = $exe }
$started = Get-Date
$lines = Invoke-Step "export" $Godot @("--headless", "--path", $root, $mode, "Windows Desktop", $target) $root
Assert-NoScriptError "export" $lines
if ($script:exitCode -ne 0 -or -not (Test-Path $pck) -or (Get-Item $pck).LastWriteTime -lt $started) {
	Stop-Build "a exportação não gravou um pacote novo. Veja $logs\export.txt"
}

# --- Conferir os arquivos da pasta do jogo ---
if (-not $PackOnly) {
	$needed = "SchoolTamers.exe", "SchoolTamers.pck", "libgodotsteam.windows.template_release.x86_64.dll", "steam_api64.dll"
	foreach ($name in $needed) {
		if (-not (Test-Path (Join-Path $game $name))) { Stop-Build "falta '$name' em $game" }
	}
	$extra = @(Get-ChildItem $game -Recurse -File | Where-Object { $needed -notcontains $_.Name })
	if ($extra.Count -gt 0) { Stop-Build "arquivo que não deveria ir ao Steam em ${game}: $($extra.Name -join ', ')" }
	$info = (Get-Item $exe).VersionInfo
	if ($info.ProductName -ne "School Tamers" -or -not $info.ProductVersion.StartsWith($version)) {
		Stop-Build "o .exe saiu com nome '$($info.ProductName)' e versão '$($info.ProductVersion)'"
	}
}
if (Test-Path (Join-Path $game "steam_appid.txt")) { Stop-Build "steam_appid.txt não pode ir na build." }

# --- Conferir o conteúdo do pacote, por fora (o jogo não leva código de teste) ---
$tres = @(Get-ChildItem (Join-Path $root "data") -Recurse -File -Filter *.tres).Count
$audio = @(Get-ChildItem (Join-Path $root "assets\audio") -Recurse -File | Where-Object { ".wav", ".ogg", ".mp3" -contains $_.Extension }).Count
$png = @(Get-ChildItem (Join-Path $root "assets\art") -Recurse -File -Filter *.png).Count
$smoke = Join-Path $root "tools\smoke\smoke_build.gd"
if ((Get-Content (Join-Path $root "tools\smoke\run_smokes.ps1") -Raw) -notmatch '\$ExpectedHash\s*=\s*"([0-9a-f]{32})"') {
	Stop-Build "hash esperado não encontrado em tools/smoke/run_smokes.ps1"
}
$hash = $Matches[1]

$userData = $env:APPDATA
try {
	## Saves e configurações de teste ficam numa pasta própria, nunca na do jogador.
	$env:APPDATA = $sandbox
	$common = "--headless", "--audio-driver", "Dummy"
	$inPack = $common + @("--main-pack", $pck, "-s")

	$source = @(Invoke-Step "resumo_projeto" $Godot ($common + @("--path", $root, "-s", $smoke, "--", "--digest")) $root) -match '^DIGEST '
	$packed = @(Invoke-Step "resumo_pacote" $Godot ($inPack + @($smoke, "--", "--digest")) $logs) -match '^DIGEST '
	if ($source.Count -ne $tres -or $packed.Count -ne $tres -or (Compare-Object $source $packed)) {
		Stop-Build "o conteúdo dos .tres no pacote difere do projeto. Compare $logs\resumo_projeto.txt e resumo_pacote.txt"
	}

	$lines = Invoke-Step "fumaca_pacote" $Godot ($inPack + @($smoke, "--", "--tres=$tres", "--audio=$audio", "--png=$png")) $logs
	Assert-NoScriptError "fumaca_pacote" $lines
	if ($script:exitCode -ne 0 -or -not ($lines -match '^SMOKE BUILD: OK')) { Stop-Build "fumaça do pacote. Veja $logs\fumaca_pacote.txt" }

	$lines = Invoke-Step "fumaca_luta" $Godot ($inPack + @((Join-Path $root "tools\smoke\smoke_seed.gd"))) $logs
	Assert-NoScriptError "fumaca_luta" $lines
	if (-not ($lines -match $hash)) { Stop-Build "a luta no pacote não deu o hash esperado. Veja $logs\fumaca_luta.txt" }

	if (-not $PackOnly) {
		## Só abre o executável e deixa rodar no menu: não há argumento de teste dentro do jogo.
		$lines = Invoke-Step "abrir_exe" $exe ($common + @("--quit-after", "600")) $logs 180
		Assert-NoScriptError "abrir_exe" $lines
		if ($script:exitCode -ne 0) { Stop-Build "o .exe saiu com código $($script:exitCode). Veja $logs\abrir_exe.txt" }
	}
} finally {
	$env:APPDATA = $userData
}

# --- SteamPipe ---
$serviceText = Get-Content (Join-Path $root "systems\net\steam_service.gd") -Raw -Encoding UTF8
if ($serviceText -notmatch 'const APP_ID := (\d+)') { Stop-Build "APP_ID não encontrado em steam_service.gd" }
$gameAppId = $Matches[1]
$steamNote = "SteamPipe: não preparado (rode com -AppId e -DepotId)."
if ($AppId -or $DepotId) {
	if ($AppId -notmatch '^\d+$' -or $DepotId -notmatch '^\d+$') { Stop-Build "-AppId e -DepotId são números e vão juntos." }
	if ($PackOnly) { Stop-Build "os .vdf só são preparados para uma build completa (sem -PackOnly)." }
	if ($gameAppId -ne $AppId) { Stop-Build "o jogo usa APP_ID $gameAppId; troque em systems/net/steam_service.gd para $AppId antes de enviar." }
	$steam = Join-Path $Output "steam"
	New-Item -ItemType Directory -Force $steam, (Join-Path $steam "output") | Out-Null
	foreach ($name in "app_build.vdf", "depot_build.vdf") {
		$text = Get-Content (Join-Path $PSScriptRoot "steam\$name") -Raw -Encoding UTF8
		$text = $text.Replace("__APPID__", $AppId).Replace("__DEPOTID__", $DepotId).Replace("__DESC__", "School Tamers $version")
		$text = $text.Replace("__CONTENT__", $game).Replace("__OUTPUT__", (Join-Path $steam "output"))
		[IO.File]::WriteAllText((Join-Path $steam $name), $text)
	}
	$steamNote = "SteamPipe: $steam\app_build.vdf (o envio está em docs/publicar-no-steam.md)."
}

# --- Resumo ---
$kind = "build completa"
if ($PackOnly) { $kind = "SÓ O PACOTE (.pck), sem executável" }
$commit = (& git -C $root rev-parse --short HEAD)
if (& git -C $root status --porcelain) { $commit += " (com mudanças sem commit)" }
$files = Get-ChildItem $game -File | ForEach-Object { "  {0}  {1:N1} MB" -f $_.Name, ($_.Length / 1MB) }
$summary = @("School Tamers $version - $kind", "Gerada em $(Get-Date -Format 'yyyy-MM-dd HH:mm') do commit $commit",
	"Pasta do jogo: $game") + $files + @("Conferido: $tres .tres iguais aos do projeto, $audio sons, $png imagens, luta com hash $hash.",
	"AppID no jogo: $gameAppId", $steamNote)
if ($gameAppId -eq "480") { $summary += "ATENÇÃO: 480 é o AppID de testes da Valve. Não envie esta build para venda." }
$summary | Out-File (Join-Path $Output "resumo.txt") -Encoding utf8
$summary | ForEach-Object { Write-Host $_ }