extends SceneTree
## Fumaça da Story 1.2: combate de debug com seed fixo, defendendo sempre.
## Roda duas vezes (processos separados) e compara o hash do log de combate.

var _main: Node
var _frames := 0
var _started := false
var _turns := 0
var _all_lines: Array[String] = []

func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null
	_main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(_main)

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 30:
		Dice.world.seed = 777
		_main._start_debug_combat()
		print("SMOKE: seed do combate = %d" % Dice.last_combat_seed)
	if _frames > 30:
		var c := _find_combat()
		if c != null:
			if not _started:
				_started = true
				print("SMOKE: arena %s" % c.grid_size)
			for l in c.log_lines:
				if _all_lines.is_empty() or _all_lines[-1] != l:
					pass
			if c.current_unit != null and c.current_unit.team == c.TEAM_PLAYER and c.pending_mode == "":
				_turns += 1
				_all_lines.append("T%d " % _turns + "|".join(c.log_lines))
				c._request(&"defend")
		elif _started:
			print("SMOKE: fim apos %d turnos, hash %s" % [_turns, "\n".join(_all_lines).md5_text()])
			return true
	return _frames > 6000

func _find_combat() -> Node:
	for ch in _main.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("combat.gd"):
			return ch
	return null
