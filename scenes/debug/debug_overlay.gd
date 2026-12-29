extends CanvasLayer
## Autoload DebugOverlay: o painel do F3 (arquitetura, Debug Tools), só em build
## de debug. Mostra o tempo de quadro (CPU e GPU), o modo, o dia e a seed.
## Escondido ele não faz nada: sem _process e sem medir a renderização.

const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Camada das ferramentas de debug (tabela de camadas da arquitetura).
const LAYER := 40
## Atualizar o texto a cada quadro custaria mais do que o que se quer medir.
const REFRESH_USEC := 250000

var _label: Label
var _last_usec := 0
var _since_refresh := 0
var _frames := 0
var _worst_usec := 0


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)
	if not BuildFlags.debug_tools:
		set_process_input(false)
		return
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_HUD
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(4, 4)
	add_child(panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_label)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_overlay") and not event.is_echo():
		get_viewport().set_input_as_handled()
		set_shown(not visible)


func set_shown(shown: bool) -> void:
	if _label == null:
		return
	visible = shown
	set_process(shown)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), shown)
	_last_usec = Time.get_ticks_usec()
	_since_refresh = 0
	_frames = 0
	_worst_usec = 0
	if shown:
		_label.text = text_for(0.0, 0.0)


func text() -> String:
	return _label.text if _label != null else ""


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame := now - _last_usec
	_last_usec = now
	_since_refresh += frame
	_frames += 1
	_worst_usec = maxi(_worst_usec, frame)
	if _since_refresh < REFRESH_USEC:
		return
	_label.text = text_for(_since_refresh / 1000.0 / _frames, _worst_usec / 1000.0)
	_since_refresh = 0
	_frames = 0
	_worst_usec = 0


## As linhas do painel, com o tempo de quadro médio e o pior da janela (ms).
func text_for(frame_ms: float, worst_ms: float) -> String:
	var vp := get_viewport().get_viewport_rid()
	var lines := PackedStringArray()
	lines.append(tr("DEBUG.OVERLAY.FRAME").format({"fps": int(Engine.get_frames_per_second()),
			"ms": "%.1f" % frame_ms, "worst": "%.1f" % worst_ms}))
	lines.append(tr("DEBUG.OVERLAY.RENDER").format({
			"cpu": "%.1f" % (RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()),
			"gpu": "%.1f" % RenderingServer.viewport_get_measured_render_time_gpu(vp)}))
	lines.append(tr("DEBUG.OVERLAY.MEMORY").format({
			"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"mem": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
			"video": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)}))
	lines.append(tr("DEBUG.OVERLAY.MODE").format({"mode": _mode_name()}))
	if GameState.player != null and GameState.player.calendar != null:
		lines.append(tr("DEBUG.OVERLAY.DAY").format({"day": GameState.player.calendar.day,
				"period": Calendar.period_name(GameState.player)}))
	lines.append(tr("DEBUG.OVERLAY.SEED").format({"seed": Dice.last_combat_seed}))
	return "\n".join(lines)


## O combate é um overlay sobre o mapa: procura o nó dele antes de dizer a cena.
func _mode_name() -> String:
	for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var script := node.get_script() as Script
		if script != null and script.resource_path == "res://scenes/combat/combat.gd":
			return tr("DEBUG.OVERLAY.COMBAT")
	var scene := get_tree().current_scene
	return scene.scene_file_path.get_file().get_basename() if scene != null else "-"