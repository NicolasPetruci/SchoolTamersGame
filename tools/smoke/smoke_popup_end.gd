extends SceneTree
var _main: Node
var _frames := 0
var _started := false
var _ended_at := -1
var _ended_ms := 0

func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null
	_main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(_main)

func _popups() -> int:
	var n := 0
	for ch in root.get_children():
		if ch is DicePopup:
			n += 1
	return n

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 30:
		## Ritmo Rápido (Story 9.12), só na memória: o popup fica o tempo que
		## cabe nos 3 s desta fumaça, sem tocar no settings.cfg.
		load("res://common/access_state.gd").rhythm = 2
		Dice.world.seed = 777
		_main._start_debug_combat()
		_started = true
	var c: Node = null
	for ch in _main.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("combat.gd"):
			c = ch
	if c != null and c.current_unit != null and c.current_unit.team == 0 and c.pending_mode == "" and c.controller.phase() == 1:
		c._request(&"defend")
	if _started and c == null and _ended_at < 0:
		_ended_at = _frames
		_ended_ms = Time.get_ticks_msec()
		print("SMOKE POPUP: luta acabou, popups na raiz = %d" % _popups())
	if _ended_at > 0 and Time.get_ticks_msec() - _ended_ms > 3000:
		print("SMOKE POPUP: 3 s depois (%d quadros), popups na raiz = %d" % [_frames - _ended_at, _popups()])
		return true
	return _frames > 2000000
