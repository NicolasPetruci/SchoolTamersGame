extends SceneTree
var _main: Node
var _frames := 0
var _c: Node

func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null
	_main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(_main)

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 30:
		Dice.world.seed = 777
		_main._start_debug_combat()
		for ch in _main.get_children():
			if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("combat.gd"):
				_c = ch
	if _frames > 30 and _c != null and is_instance_valid(_c):
		if _c.current_unit != null and _c.current_unit.team == 0 and _c.pending_mode == "" and _c.controller.phase() == 1:
			_c._request(&"defend")
		if _c._dice_popup.history.size() >= 6:
			print("SMOKE ROLLS: %d no log" % _c._dice_popup.history.size())
			for line in _c._dice_popup.history.slice(0, 6):
				print("SMOKE ROLL: " + line)
			return true
	return _frames > 400
