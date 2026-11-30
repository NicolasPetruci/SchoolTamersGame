extends SceneTree

var _n := 0
var _main: Node
var _started := false
var _turns := 0

func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null
	_main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(_main)

func _find_combat() -> Node:
	for c in _main.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("combat.gd"):
			return c
	return null

func _process(_d: float) -> bool:
	_n += 1
	if _n == 20:
		var monster = _main.wild_monsters[0]
		var sizes := {}
		for i in 200:
			var team: Array = load("res://systems/exploration/encounter_builder.gd").build(monster.creature.species_id, Dice.world)
			var k: int = team.size()
			var kinds := {}
			for cr in team: kinds[cr.species_id] = true
			if kinds.size() > 1: sizes["misto"] = sizes.get("misto", 0) + 1
			sizes[k] = sizes.get(k, 0) + 1
		print("SMOKE: tamanhos de encontro em 200 sorteios = %s" % sizes)
		_main._on_wild_monster_bumped(monster)
		print("SMOKE: esbarrao disparado")
	if _n > 20:
		var c = _find_combat()
		if c != null:
			_started = true
			if c.current_unit != null and c.current_unit.team == c.TEAM_PLAYER and c.pending_mode == "":
				_turns += 1
				c._request(&"defend")
		elif _started:
			print("SMOKE: encontro terminou apos %d turnos do jogador" % _turns)
			return true
	return _n > 6000