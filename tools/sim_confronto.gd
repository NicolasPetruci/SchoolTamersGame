extends Node
## Mede a taxa de vitória do confronto final (Story 10.5) com lutas inteiras
## jogadas pela IA dos dois lados. O lado do jogador só ataca e faz a troca
## obrigatória: sem ações do aluno, itens nem troca voluntária, então quem joga
## vence um pouco mais que o número daqui. Rodar:
##   godot --headless --path . tools/sim_confronto.tscn -- [lutas]

const TURN_LIMIT := 300
## Perfis no Dia 28: os níveis do time (fraco, médio, forte) e as pontas.
const PROFILES := {"minimo": [1], "fraco": [2], "fraco2": [3, 2], "medio": [4, 4], "medio3": [4, 4, 3],
		"forte": [7, 6, 6], "muito_forte": [12, 11, 11]}
const STARTERS: Array[StringName] = [&"tartaruga_de_cristal", &"serpente_basilisco", &"lobo_negro_do_mar",
		&"dragao_do_fim_filhote"]

var _turns := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var fights := int(args[0]) if args.size() > 0 else 400
	for profile: String in PROFILES:
		var wins := 0
		var total_turns := 0
		var unfinished := 0
		for seed_value in range(1, fights + 1):
			var outcome := _fight(PROFILES[profile], seed_value)
			wins += int(outcome == &"victory")
			unfinished += int(outcome == &"ongoing")
			total_turns += _turns
		print("%-12s niveis %s: vitoria %5.1f%%  turnos %.1f  sem fim %d" % [profile, PROFILES[profile],
				100.0 * wins / fights, float(total_turns) / fights, unfinished])
	get_tree().quit()


func _fight(levels: Array, seed_value: int) -> StringName:
	Dice.set_seed(seed_value)
	var state := CombatState.new()
	var events := CombatEvents.new()
	var controller := CombatController.new(state, events)
	CombatArena.generate_shape(state)
	var team: Array[CreatureData] = []
	for i in levels.size():
		team.append(CreatureFactory.from_species(STARTERS[(seed_value + i) % STARTERS.size()], levels[i]))
	var foes := Confrontation.enemies(team)
	var player_spawns := CombatArena.spawn_positions(state, 0, 1)
	var enemy_spawns := CombatArena.spawn_positions(state, state.grid_size.x - 1, foes.size())
	var own := CombatUnit.new()
	own.creature = team[0]
	own.team = CombatState.TEAM_PLAYER
	own.grid_pos = player_spawns[0]
	state.units.append(own)
	for i in range(1, team.size()):
		state.player_bench.append(team[i])
	for i in foes.size():
		var unit := CombatUnit.new()
		unit.creature = foes[i]
		unit.team = CombatState.TEAM_ENEMY
		unit.grid_pos = enemy_spawns[i]
		state.units.append(unit)
	CombatArena.generate_terrain(state, player_spawns + enemy_spawns)
	for unit in state.units:
		unit.initiative = Dice.roll(20)
		unit.dodges_remaining = unit.effective_max_dodges()
	state.turn_order.assign(CombatRules.sort_by_initiative(state.units, func(u: CombatUnit) -> int: return u.initiative))
	state.round_number = 1
	_turns = 0
	controller.turn_gate = func() -> StringName:
		if controller.needs_forced_swap():
			controller.replace_player_creature(state.eligible_bench_creature())
		if state.battle_outcome() != &"ongoing":
			return CombatController.GATE_FINISHED
		return CombatController.GATE_CONTINUE
	controller.reaction_window_opened.connect(func(ctx: Dictionary) -> void:
		controller.submit(CombatController.reaction_command(ctx.side, ctx.options[0], true)))
	controller.turn_ready.connect(func(unit: CombatUnit, first: bool) -> void:
		if first:
			_turns += 1
			controller.ai.begin_turn()
		if _turns <= TURN_LIMIT:
			controller.submit(controller.ai.next_command(unit)))
	controller.begin_first_round()
	controller.apply_rivalry()
	controller.start_next_turn()
	return state.battle_outcome()
