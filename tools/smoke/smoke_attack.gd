extends SceneTree
## Fumaça da Story 1.3: o jogador ataca (Técnica se der, senão básico) até a luta acabar.

var _main: Node
var _frames := 0
var _started := false
var _turns := 0
var _seen := {}
var _last_unit = null
var _last_index := -2
var _moved := false

func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null
	_main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(_main)

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 30:
		Dice.world.seed = 4321
		if OS.get_cmdline_user_args().has("bump"):
			_main._on_wild_monster_bumped(_main.wild_monsters[0])
		else:
			_main._start_debug_combat()
	if _frames > 30:
		var c := _find_combat()
		if c != null:
			if not _started:
				_started = true
				for u in c.units:
					print("SMOKE: unidade %s time %d tipos %s afinidades %s ataques %d" % [u.creature.creature_name, u.team, u.creature.types, u.creature.arcane_affinities, u.creature.attacks.size()])
			for l in c.log_lines:
				if not _seen.has(l):
					_seen[l] = true
					if "tipo de criatura" in l or "imune" in l or "fraqueza" in l or "resiste" in l or "Defesa" in l:
						print("SMOKE LOG: " + l)
			if c.current_unit != null and c.current_unit.team == c.TEAM_PLAYER and c.pending_mode == "" and c.controller.phase() == 1:
				if c.current_unit != _last_unit or c.state.turn_index != _last_index:
					_last_unit = c.current_unit
					_last_index = c.state.turn_index
					_moved = false
					_turns += 1
				var target = c.controller.ai.closest_enemy_of(c.current_unit)
				if target == null:
					c._request(&"defend")
				else:
					var dist: int = c._grid_distance(c.current_unit.grid_pos, target.grid_pos)
					var used := false
					for a in c.current_unit.creature.attacks:
						if not a.is_area_effect and dist <= a.range_squares and c.controller.has_enough_resource(c.current_unit, a.cost_type, a.cost_amount):
							c._request(&"technique", {"cell": target.grid_pos, "attack_index": c.current_unit.creature.attacks.find(a)})
							used = true
							break
					if not used and dist <= 1:
						c._request(&"basic_attack", {"cell": target.grid_pos})
					elif not used and not _moved:
						_moved = true
						var path: Array = c.controller.ai.bfs_path_to_adjacent(c.current_unit.grid_pos, target.grid_pos)
						var steps := mini(path.size(), c.current_unit.effective_movement())
						if steps > 0:
							c._request(&"move", {"cell": path[steps - 1]})
						else:
							c._request(&"defend")
					elif not used:
						c._request(&"defend")
		elif _started:
			print("SMOKE: fim apos %d turnos do jogador" % _turns)
			return true
	return _frames > 8000

func _find_combat() -> Node:
	for ch in _main.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("combat.gd"):
			return ch
	return null
