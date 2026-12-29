extends SceneTree
## Medição repetível de desempenho (Story 10.8), em janela real, sem vsync nem
## limite de quadros: pátio, litoral (dia e noite, com a lanterna) e combate
## 20×20 com 5 unidades. Uso:
##   godot --audio-driver Dummy --resolution 1360x768 --path . -s tools/perf/perf.gd -- [opções]
## Opções: seconds=4 (medição por cenário), warmup=2, shots=<prefixo> (grava
## <prefixo>_<cenário>.png), only=patio,litoral,combate.
## Rode sempre com um APPDATA próprio: a ferramenta cria um jogador novo.

const SEED := 4321
const HUB := "res://scenes/school/school_hub.tscn"
const REGION := "res://scenes/region/region.tscn"
const COMBAT := "res://scenes/combat/combat.tscn"
const NIGHT := 2

var _seconds := 4.0
var _warmup := 2.0
var _shots := ""
var _only: PackedStringArray = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		match pair[0]:
			"seconds":
				_seconds = float(pair[1])
			"warmup":
				_warmup = float(pair[1])
			"shots":
				_shots = pair[1]
			"only":
				_only = pair[1].split(",")
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("PERF máquina: %s | %s | %s %s | janela %s" % [OS.get_processor_name(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(),
			RenderingServer.get_current_rendering_method(), DisplayServer.window_get_size()])
	print("PERF cenário        | quadro med   p95  pior (ms) | cpu med  p95 | gpu med  p95 | draws | mem MB | vídeo MB")
	## No primeiro início o Lit compila os shaders atrás de um aviso: nada se mede
	## enquanto isso, e o tempo é o que o jogador espera.
	var precompiler: Node = root.get_node("LitManager").precompiler
	while precompiler != null and precompiler.is_processing():
		await process_frame
	print("PERF shaders do Lit prontos aos %d ms do início (%d na lista)" % [Time.get_ticks_msec(),
			precompiler._work.size() if precompiler != null else 0])
	var dice: Script = load("res://common/dice.gd")
	if _wants("patio") or _wants("combate"):
		dice.world.seed = SEED
		var hub: Node = await _open(HUB)
		if _wants("patio"):
			await _measure_map(hub, "patio", hub._lit_ambient)
		if _wants("combate"):
			await _measure_combat(hub)
		await _close(hub)
	if _wants("litoral"):
		dice.world.seed = SEED
		var region: Node = await _open(REGION)
		await _measure_map(region, "litoral", region.lit_ambient)
		await _close(region)
	quit()


func _wants(name: String) -> bool:
	return _only.is_empty() or _only.has(name)


func _open(path: String) -> Node:
	var began := Time.get_ticks_usec()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	print("PERF abrir %s: %.0f ms" % [path.get_file(), (Time.get_ticks_usec() - began) / 1000.0])
	await _clear_overlays(scene)
	return scene


func _close(scene: Node) -> void:
	scene.queue_free()
	await process_frame
	await process_frame


## A chegada do jogo novo pode abrir cena, aviso ou diálogo: fecha tudo para o
## que se mede ser o mapa.
func _clear_overlays(scene: Node) -> void:
	for i in 20:
		await create_timer(0.1).timeout
		var removed := false
		for node in scene.get_children() + root.get_children():
			var script: Script = node.get_script()
			if node == scene or script == null:
				continue
			var path := script.resource_path
			if path.ends_with("cutscene_player.gd") or path.ends_with("choice_dialog.gd") \
					or path.ends_with("dialogue_box.gd") or path.ends_with("week_banner.gd"):
				node.queue_free()
				removed = true
		if not removed and i > 5:
			return


func _measure_map(scene: Node, label: String, light: Node) -> void:
	var player: Resource = root.get_node("GameState").player
	for period: int in [0, NIGHT]:
		player.calendar.period = period
		light.sync()
		await _clear_overlays(scene)
		await _sample("%s %s" % [label, "noite" if period == NIGHT else "dia"])
	player.calendar.period = 0
	light.sync()


## 20×20 (com os cantos e buracos do BalanceConfig), 1 criatura contra 4: o
## teto de unidades da luta selvagem. Mede parado no turno do jogador.
func _measure_combat(hub: Node) -> void:
	var balance: Resource = load("res://resources/balance/balance_config.gd").current()
	balance.arena_min_width = 20
	balance.arena_max_width = 20
	balance.arena_min_height = 20
	balance.arena_max_height = 20
	var factory: Script = load("res://common/creature_factory.gd")
	## Array tipado sem citar a classe: este script compila antes dos autoloads.
	var creature_class: Script = load("res://resources/creature/creature.gd")
	var allies := Array([factory.from_species(balance.debug_player_species)], TYPE_OBJECT, &"Resource", creature_class)
	var enemies := Array([], TYPE_OBJECT, &"Resource", creature_class)
	for i in 4:
		enemies.append(factory.from_species(balance.debug_enemy_species))
	hub._enter_combat()
	var began := Time.get_ticks_usec()
	var combat: Node = load(COMBAT).instantiate()
	hub.add_child(combat)
	combat.forced_seed = SEED
	combat.student = hub.player.data.student
	combat.arena_place = &"escola"
	combat.start_combat(allies, enemies)
	await process_frame
	await process_frame
	print("PERF montar combate: %.0f ms (arena %s, %d unidades)" % [(Time.get_ticks_usec() - began) / 1000.0,
			combat.grid_size, combat.units.size()])
	## Espera o turno do jogador, com a luta parada.
	for i in 200:
		await create_timer(0.1).timeout
		if combat.current_unit != null and combat.current_unit.team == combat.TEAM_PLAYER:
			break
	await _sample("combate 20x20")
	_time_calls("combat._process", func() -> void: combat._process(0.0), 2000)
	_time_calls("combat._refresh_grid_ui", func() -> void: combat._refresh_grid_ui(), 200)
	combat.queue_free()
	await process_frame
	hub._exit_combat()


func _time_calls(label: String, call: Callable, times: int) -> void:
	var costs: Array[float] = []
	for i in times:
		var began := Time.get_ticks_usec()
		call.call()
		costs.append((Time.get_ticks_usec() - began) / 1000.0)
	print("PERF custo %s: mediana %.3f ms, p95 %.3f ms (%d chamadas)" % [label,
			_percentile(costs, 0.5), _percentile(costs, 0.95), times])


func _sample(label: String) -> void:
	await create_timer(_warmup).timeout
	var vp := root.get_viewport_rid()
	var frames: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var draws := 0.0
	var last := Time.get_ticks_usec()
	var until := last + int(_seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("PERF %-14s | %10.3f %6.3f %6.3f | %7.3f %5.3f | %7.3f %5.3f | %5d | %6.1f | %6.1f" % [label,
			_percentile(frames, 0.5), _percentile(frames, 0.95), _percentile(frames, 1.0),
			_percentile(cpu, 0.5), _percentile(cpu, 0.95), _percentile(gpu, 0.5), _percentile(gpu, 0.95), int(draws),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [_shots, label.replace(" ", "_")])


static func _percentile(values: Array[float], rank: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(rank * sorted.size()))]