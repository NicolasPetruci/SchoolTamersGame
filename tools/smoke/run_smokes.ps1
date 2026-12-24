# Fumaças de regressão do combate (retrospectiva do Epic 1, item 1).
# Uso, na raiz do projeto:
#   powershell -ExecutionPolicy Bypass -File tools/smoke/run_smokes.ps1 -Godot "C:\caminho\Godot_console.exe"
# ou defina a variável de ambiente GODOT com o executável (de console) do Godot 4.7.2.
#
# Oráculo: a luta com seed fixo (smoke_seed) roda duas vezes e o hash tem de
# ser igual nas duas e igual a $ExpectedHash. Quando uma história muda o jogo
# DE PROPÓSITO, atualizar $ExpectedHash e registrar no Dev Agent Record.

param(
	[string]$Godot = $env:GODOT
)

$ExpectedHash = "4cb816d1e1483524064681b25e8dac9c"

if (-not $Godot -or -not (Test-Path $Godot)) {
	Write-Error "Informe o executavel do Godot com -Godot ou na variavel GODOT."
	exit 2
}

$smokeDir = Join-Path $PSScriptRoot "."
$failed = $false

function Invoke-Smoke([string]$name, [string[]]$extra = @()) {
	$path = Join-Path $smokeDir "$name.gd"
	$args = @("--headless", "--path", ".", "-s", $path) + $extra
	$lines = & $Godot @args 2>&1 | ForEach-Object { "$_" }
	$errors = $lines | Where-Object { $_ -match "SCRIPT ERROR" }
	$smoke = $lines | Where-Object { $_ -match "^SMOKE" }
	Write-Host "== $name $($extra -join ' ')"
	$smoke | Select-Object -Last 3 | ForEach-Object { Write-Host "  $_" }
	if ($errors) {
		$errors | Select-Object -First 3 | ForEach-Object { Write-Host "  $_" }
		$script:failed = $true
	}
	return $smoke
}

$hashes = @()
foreach ($i in 1..2) {
	$out = Invoke-Smoke "smoke_seed"
	$hashLine = $out | Where-Object { $_ -match "hash ([0-9a-f]{32})" } | Select-Object -Last 1
	if ($hashLine -match "hash ([0-9a-f]{32})") { $hashes += $Matches[1] } else { $failed = $true }
}
if ($hashes.Count -ne 2 -or $hashes[0] -ne $hashes[1]) {
	Write-Host "FALHA: hash diferente entre as duas rodadas ($($hashes -join ' / '))"
	$failed = $true
} elseif ($hashes[0] -ne $ExpectedHash) {
	Write-Host "FALHA: hash $($hashes[0]) diferente do esperado $ExpectedHash"
	$failed = $true
} else {
	Write-Host "OK: hash $ExpectedHash nas duas rodadas"
}

foreach ($check in @(
	@{ name = "smoke_attack"; extra = @(); want = "fim apos" },
	@{ name = "smoke_attack"; extra = @("--", "bump"); want = "fim apos" },
	@{ name = "smoke_bump"; extra = @(); want = "encontro terminou" },
	@{ name = "smoke_rolls"; extra = @(); want = "SMOKE ROLL" },
	@{ name = "smoke_popup_end"; extra = @(); want = "popups na raiz = 0" },
	@{ name = "smoke_pvp"; extra = @(); want = "SMOKE PVP: OK" },
	@{ name = "smoke_pvp"; extra = @("--", "queda"); want = "SMOKE PVP: OK" }
)) {
	$out = Invoke-Smoke $check.name $check.extra
	if (-not ($out | Where-Object { $_ -match [regex]::Escape($check.want) })) {
		Write-Host "FALHA: $($check.name) nao chegou em '$($check.want)'"
		$failed = $true
	}
}

if ($failed) { exit 1 }
Write-Host "Fumacas OK."
exit 0
