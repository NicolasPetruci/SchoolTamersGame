# Story 10.9: o mês inteiro pelas telas, por perfil e semente, e as interrupções.
# Uso, na raiz do projeto:
#   powershell -ExecutionPolicy Bypass -File tools/smoke/month/run_month.ps1 -Godot "C:\caminho\Godot_console.exe"
# Cada execução tem APPDATA próprio numa pasta temporária (o roteiro grava e
# sobrescreve saves: nunca nos do usuário).

param(
	[string]$Godot = $env:GODOT,
	[int[]]$Seeds = @(1, 2, 3),
	[int]$Parallel = 6
)

if (-not $Godot -or -not (Test-Path $Godot)) {
	Write-Error "Informe o executavel do Godot com -Godot ou na variavel GODOT."
	exit 2
}

$root = Join-Path $env:TEMP "month_run_$PID"
$previousAppData = $env:APPDATA
$fixtures = "res://tests/fixtures/saves"
$common = "--headless --audio-driver Dummy --path . --fixed-fps 10 -s tools/smoke/month/month_run.gd --"

# Cada tarefa é uma lista de passos que dividem o mesmo APPDATA, um depois do outro.
$tasks = @()
foreach ($p in "cuidadoso", "descuidado", "explorador", "sem_ovo", "ovo_chocado") {
	foreach ($s in $Seeds) {
		$tasks += , @{ name = "${p}_$s"; steps = @("profile=$p seed=$s") }
	}
}
foreach ($k in "cena", "luta", "viagem", "gravacao") {
	foreach ($s in $Seeds) {
		$tasks += , @{ name = "kill_${k}_$s"; steps = @("profile=cuidadoso seed=$s kill=$k", "profile=cuidadoso seed=$s mode=resume days=3") }
	}
}
foreach ($f in "slot_0_prototipo", "player_antes_da_3_2", "player_ovo_antes_da_3_3") {
	$tasks += , @{ name = "old_$f"; steps = @("profile=cuidadoso seed=1 mode=resume days=8 fixture=$fixtures/$f.tres") }
}

function Start-Step($task) {
	$env:APPDATA = Join-Path $root "month_$($task.name)"
	New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
	$task.log = Join-Path $root "$($task.name)_$($task.index).log"
	$task.process = Start-Process -FilePath $Godot -ArgumentList "$common $($task.steps[$task.index])" `
		-RedirectStandardOutput $task.log -RedirectStandardError "$($task.log).err" -NoNewWindow -PassThru
	$null = $task.process.Handle
	$task.started = Get-Date
}

$failed = @()
$queue = [System.Collections.Queue]::new()
$tasks | ForEach-Object { $_.index = 0; $queue.Enqueue($_) }
$running = @()
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
	while ($queue.Count -gt 0 -and $running.Count -lt $Parallel) {
		$task = $queue.Dequeue()
		Start-Step $task
		$running += , $task
	}
	Start-Sleep -Milliseconds 500
	$still = @()
	foreach ($task in $running) {
		if (-not $task.process.HasExited) {
			if (((Get-Date) - $task.started).TotalSeconds -lt 420) { $still += , $task; continue }
			# O console sobe o jogo num processo filho: os dois caem.
			Get-CimInstance Win32_Process -Filter "ParentProcessId = $($task.process.Id)" |
				ForEach-Object { Stop-Process -Id $_.ProcessId -Confirm:$false -ErrorAction SilentlyContinue }
			Stop-Process -Id $task.process.Id -Confirm:$false -ErrorAction SilentlyContinue
			$failed += "$($task.name): passou de 420 s"
			continue
		}
		$lines = @(Get-Content $task.log, "$($task.log).err" -Encoding UTF8)
		# O passo que se mata não tem código de saída que valha: vale a marca.
		$dies = $task.steps[$task.index] -match "kill="
		$bad = @($lines | Where-Object { $_ -match "^BOT FAIL|^SCRIPT ERROR" })
		if ($dies -and -not ($lines -match "^BOT KILL")) { $bad += "nao chegou ao ponto de interrupcao" }
		if (-not $dies -and ($task.process.ExitCode -ne 0 -or -not ($lines -match "^BOT RESULT"))) { $bad += "codigo $($task.process.ExitCode)" }
		if ($bad) {
			$failed += "$($task.name): $($bad[0])"
		} elseif ($task.index + 1 -lt $task.steps.Count) {
			$task.index += 1
			Start-Step $task
			$still += , $task
			continue
		}
		Write-Host "$(if ($bad) { 'FALHA' } else { 'ok   ' }) $($task.name)"
	}
	$running = $still
}
$env:APPDATA = $previousAppData

Write-Host "Logs em $root"
if ($failed) {
	$failed | ForEach-Object { Write-Host "FALHA: $_" }
	exit 1
}
Write-Host "SMOKE MONTH: OK"
exit 0
