extends SceneTree
## Fumaça das Stories 8.3 e 8.4: uma partida 1v1 inteira entre dois processos
## locais. Os dois lados usam item e trocam pela bolsa no primeiro turno (a
## fumaça exige os dois), e na 2ª rodada o host põe guardas e efeitos nas duas
## criaturas, para as durações serem comparadas sem depender de sorte.
##   godot --headless --path . -s tools/smoke/smoke_pvp.gd
##   godot --headless --path . -s tools/smoke/smoke_pvp.gd -- queda
## A segunda forma derruba o cliente no meio: o host tem de avisar e sair.
## "-- recusa" manda um time impossível do cliente e "-- versao" uma versão
## diferente: os dois lados têm de dizer o motivo sem começar a luta.
## Sem papel nos argumentos é o condutor: abre host e cliente em 127.0.0.1 (cada um com
## APPDATA próprio, nunca o do usuário), espera os dois e compara a arena, cada
## estado (o que o host tinha x o que o cliente aplicou), as rolagens e o save.
## Com "-- host|client <pasta>" (e "queda") é um dos lados.

const PORT := 18931
const ACTION_MSEC := 60
const SIDE_TIMEOUT_MSEC := 45000
const RUN_TIMEOUT_MSEC := 55000
const PVP_SCENE := "res://scenes/pvp/pvp_match.tscn"
## Time (ativa, reserva) e bolsa de cada lado. Nomes e itens diferentes, para
## ver no fio que os do host não chegam ao cliente antes da hora.
const TEAMS := {"host": [["HostAtiva", &"lobo_sombrio"], ["HostReserva", &"slime"]],
		"client": [["ClienteAtiva", &"slime"], ["ClienteReserva", &"lobo_sombrio"]]}
const BAGS := {"host": {&"peixe_na_brasa": 3, &"cha_gelado": 1}, "client": {&"pocao_pequena": 3}}
const HOST_ITEMS := ["peixe_na_brasa", "cha_gelado"]

var _role := ""
var _drop := false
## "", "recusa" ou "versao".
var _refusal := ""
var _dir := ""
var _started_msec := 0
var _pids: Array[int] = []
var _frames := 0

var _network: Node
var _match: Node
var _combat: CanvasLayer
var _states: Array[String] = []
var _rolls: Array[String] = []
var _used := {}
var _item_done := false
var _swap_done := false
var _effects_done := false
## Só no cliente: o que chegou pelo fio antes de a reserva do host entrar.
var _wire_leaks: Array[String] = []
var _host_swapped := false
var _summary := {}
var _my_turns := 0
var _round_seen := -1
var _step := 0
var _last_action := 0
var _sent_garbage := false
var _sent_out_of_turn := false
var _over_at := 0
var _left := false


func _initialize() -> void:
	_started_msec = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	_drop = args.has("queda")
	for mode in ["recusa", "versao"]:
		if args.has(mode):
			_refusal = mode
	if args.size() >= 2:
		_role = args[0]
		_dir = args[1]
	else:
		_start_sides()


func _process(_delta: float) -> bool:
	_frames += 1
	if _role == "":
		return _wait_sides()
	if Time.get_ticks_msec() - _started_msec > SIDE_TIMEOUT_MSEC:
		_write_result("tempo esgotado")
		return true
	if _frames == 2:
		_setup_side()
	if _match != null and _match.over:
		if _over_at == 0:
			_over_at = Time.get_ticks_msec()
		elif not _left and Time.get_ticks_msec() - _over_at > 300:
			_left = true
			_summary["result_text"] = _match.dialog.text() if _match.dialog != null else ""
			_summary["students"] = _match.students.size()
			if _combat != null:
				_summary["bench_work"] = _bench_work()
			_match.leave_runner = func() -> void: _write_result("")
			_match.leave()
		return _summary.has("done")
	if _combat != null and not _left:
		if _drop and _role == "client" and _my_turns >= 2:
			_left = true
			_network.disconnect_game()
			_write_result("")
			return true
		_drive()
	return false


# --- Condutor ---

func _start_sides() -> void:
	## Na pasta temporária: nada da fumaça vai para o user:// do jogo.
	_dir = OS.get_temp_dir().path_join("school_tamers_smoke_pvp_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_dir)
	var original := OS.get_environment("APPDATA")
	for side in ["host", "client"]:
		var app := _dir.path_join("app_" + side)
		DirAccess.make_dir_recursive_absolute(app)
		OS.set_environment("APPDATA", app)
		var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"--log-file", _dir.path_join(side + ".log"), "-s", "tools/smoke/smoke_pvp.gd", "--", side, _dir]
		if _drop:
			args.append("queda")
		if _refusal != "":
			args.append(_refusal)
		var pid := OS.create_process(OS.get_executable_path(), args)
		_pids.append(pid)
	OS.set_environment("APPDATA", original)
	print("SMOKE PVP: processos %s, pasta %s" % [_pids, _dir])


func _wait_sides() -> bool:
	OS.delay_msec(50)
	var running := _pids.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
	if not running.is_empty():
		if Time.get_ticks_msec() - _started_msec < RUN_TIMEOUT_MSEC:
			return false
		## Só os que esta fumaça abriu.
		for pid: int in running:
			OS.kill(pid)
		print("SMOKE PVP FALHA: tempo esgotado")
	_compare()
	return true


func _compare() -> void:
	var problems: Array[String] = []
	var sides := {}
	for side in ["host", "client"]:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join(side + ".json")))
		if not data is Dictionary:
			print("SMOKE PVP FALHA: %s sem resultado (ver %s)" % [side, _dir.path_join(side + ".log")])
			quit(1)
			return
		sides[side] = data
		if data.error != "":
			problems.append("%s: %s" % [side, data.error])
		if data.save_before == "" or data.save_before != data.save_after:
			problems.append("%s: o save mudou" % side)
		for line in FileAccess.get_file_as_string(_dir.path_join(side + ".log")).split("\n"):
			if line.contains("SCRIPT ERROR") or line.begins_with("ERROR:") and not line.contains("at exit"):
				problems.append("%s: %s" % [side, line.strip_edges()])
	var host: Dictionary = sides.host
	var client: Dictionary = sides.client
	if _refusal != "":
		print("SMOKE PVP %s: host '%s' / cliente '%s'" % [_refusal, host.result_text, client.result_text])
		var expected := {"recusa": ["outro jogador não foi aceito", "seu time não foi aceito"], "versao": ["Versões diferentes", "Versões diferentes"]}
		if not str(host.result_text).contains(expected[_refusal][0]) or not str(client.result_text).contains(expected[_refusal][1]):
			problems.append("recusa sem o texto certo")
		if not host.states.is_empty() or not client.states.is_empty():
			problems.append("a luta comecou")
		_report(problems)
		return
	if _drop:
		print("SMOKE PVP queda: host '%s'" % host.result_text)
		if not str(host.result_text).contains("saiu"):
			problems.append("o host nao avisou a queda")
		_report(problems)
		return
	for side in ["host", "client"]:
		if int(sides[side].get("students", 0)) != 2:
			problems.append("%s: os alunos nao chegaram" % side)
	problems.append_array(_check_bag_and_effects(host, client))
	if host.arena != client.arena:
		problems.append("arenas diferentes")
	if host.states.size() != client.states.size() or host.states.is_empty():
		problems.append("estados: host %d, cliente %d" % [host.states.size(), client.states.size()])
	for i in mini(host.states.size(), client.states.size()):
		if host.states[i] != client.states[i]:
			problems.append("estado %d diferente:\n  host    %s\n  cliente %s" % [i, host.states[i], client.states[i]])
			break
	if host.rolls != client.rolls or host.rolls.is_empty():
		problems.append("rolagens diferentes: host %d, cliente %d" % [host.rolls.size(), client.rolls.size()])
	if host.result_text == client.result_text:
		problems.append("os dois lados com o mesmo resultado: %s" % host.result_text)
	print("SMOKE PVP: arena %s; %d estados e %d rolagens iguais; acoes host %s; acoes cliente %s" % [
			host.arena.size, host.states.size(), host.rolls.size(), host.used, client.used])
	print("SMOKE PVP: host '%s' / cliente '%s' em %.1f s" % [host.result_text, client.result_text, (Time.get_ticks_msec() - _started_msec) / 1000.0])
	_report(problems)


func _report(problems: Array[String]) -> void:
	for problem in problems.slice(0, 10):
		print("SMOKE PVP FALHA: " + problem)
	if problems.is_empty():
		print("SMOKE PVP: OK")
	quit(0 if problems.is_empty() else 1)


## As duas ações aconteceram dos dois lados, os estados (já comparados um a um)
## levaram guarda, efeito e modificador com a duração andando, e nada do host
## vazou para o cliente.
func _check_bag_and_effects(host: Dictionary, client: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for side: Dictionary in [host, client]:
		var work: Dictionary = side.get("bench_work", {})
		if int(side.used.get("use_item", 0)) != 1 or int(side.used.get("swap", 0)) != 1 or int(work.get("spent", 0)) != 1 \
				or int(work.get("bonus", -1)) != int(work.get("max_bonus", 0)) - 2:
			problems.append("item ou troca nao aconteceu: %s %s" % [side.used, work])
	for leak: String in client.get("wire_leaks", []):
		problems.append(leak)
	var seen := [{}, {}]
	for text: String in host.states:
		var units: Array = JSON.parse_string(text).units
		for i in 2:
			if int(units[i].slot) != 0:
				seen[i]["swapped"] = true
			for guard: Array in units[i].guards:
				seen[i].get_or_add("guard_turns", {})[int(guard[1])] = true
			if not units[i].negative.is_empty():
				seen[i].get_or_add("effect_turns", {})[int(units[i].negative[1])] = true
			for modifier: Array in units[i].modifiers:
				seen[i].get_or_add("modifier_turns", {})[int(modifier[2])] = true
	for i in 2:
		for key in ["swapped", "guard_turns", "effect_turns", "modifier_turns"]:
			if not seen[i].has(key) or (seen[i][key] is Dictionary and seen[i][key].size() < 2):
				problems.append("lado %d: faltou ver %s (%s)" % [i, key, seen[i].get(key)])
	print("SMOKE PVP: trocas e itens dos dois lados; duracoes vistas %s" % [seen])
	return problems


# --- Um lado ---

func _setup_side() -> void:
	_network = root.get_node("NetworkManager")
	var game_state := root.get_node("GameState")
	var save_manager := root.get_node("SaveManager")
	## Save de verdade no APPDATA deste processo: o time sai dele como no menu.
	var player: Resource = load("res://resources/player/player.gd").new()
	## Nível máximo: Vida e reservas folgadas dentro das regras (o host confere o
	## time), para a partida passar por todas as ações e acabar na fuga do cliente.
	for entry: Array in TEAMS[_role]:
		var creature: Resource = load("res://common/creature_factory.gd").from_species(entry[1], 30)
		creature.creature_name = entry[0]
		player.inventory.add_creature(creature)
	for id: StringName in BAGS[_role]:
		player.inventory.add_item(root.get_node("ContentDB").item(id), BAGS[_role][id])
	player.student = load("res://systems/progression/student_factory.gd").create("Fumaça", 0, &"orc", [], [], &"mago", 0, {1: 1}, 1)
	game_state.player = player
	save_manager.save_game(1, Vector2.ZERO)
	game_state.player = null
	_summary["save_before"] = _save_hash()
	var data: Resource = save_manager.load_slot(1)
	game_state.pvp_team = load("res://systems/net/team_validator.gd").pack(data.player_data)
	if _refusal == "recusa" and _role == "client":
		game_state.pvp_team.creatures[0].vida.max = 9999
	if _role == "host":
		_network.player_connected.connect(func(_id: int) -> void: _open_match.call_deferred())
		if not _network.host_game(PORT):
			_write_result("porta %d ocupada" % PORT)
			quit(1)
	else:
		_network.connection_succeeded.connect(func() -> void: _open_match.call_deferred())
		_network.join_game("127.0.0.1", PORT)


func _save_hash() -> String:
	return FileAccess.get_md5("user://saves/slot_1.json")


func _open_match() -> void:
	_match = load(PVP_SCENE).instantiate()
	_match.child_entered_tree.connect(_on_match_child)
	if _refusal == "versao" and _role == "client":
		_match.version = "0.0.1"
	root.add_child(_match)


func _on_match_child(node: Node) -> void:
	if node.name != &"Combat":
		return
	_combat = node
	_combat.net_state_synced.connect(_on_state)
	_combat.events.roll_made.connect(func(roll: Dictionary) -> void: _rolls.append(load("res://scenes/combat/roll_text.gd").format(roll)))


func _on_state(snapshot: Dictionary) -> void:
	var bridge: GDScript = load("res://systems/net/combat_net_bridge.gd")
	var current: Dictionary = snapshot
	if _role == "client":
		_check_wire(snapshot)
		## O que o cliente tem DEPOIS de aplicar, não a mensagem recebida.
		var lines: Array[String] = []
		lines.assign(_combat.log_lines)
		current = bridge.serialize_state(_combat.state, lines, snapshot.awaiting, snapshot.winner, 1, snapshot.notice)
	_states.append(JSON.stringify(current, "", true))
	if not _summary.has("arena"):
		var cells: Array = _combat.valid_cells.keys()
		cells.sort()
		_summary["arena"] = {"size": str(_combat.grid_size), "cells": str(cells), "heights": var_to_str(_combat.terrain_heights).md5_text(),
				"trees": JSON.stringify(current.trees), "obstacles": JSON.stringify(current.obstacles)}


## A bolsa do host nunca chega; a reserva dele, só quando entra em campo.
func _check_wire(snapshot: Dictionary) -> void:
	var texts := [var_to_str(snapshot)]
	if _states.is_empty():
		texts.append(var_to_str(_match.setup_received))
	if snapshot.units[0].slot != 0:
		_host_swapped = true
	for text: String in texts:
		for item: String in HOST_ITEMS:
			if text.contains(item):
				_wire_leaks.append("item do host no fio: " + item)
		if not _host_swapped and text.contains("HostReserva"):
			_wire_leaks.append("reserva do host no fio antes de entrar")


## Quantos itens este lado gastou e quantas ações bônus sobraram.
func _bench_work() -> Dictionary:
	var side: Object = _combat.state.side_state(_combat.local_side)
	var left := 0
	for stack: Resource in side.bag:
		left += stack.quantity
	var total := 0
	for quantity: int in BAGS[_role].values():
		total += quantity
	return {"spent": total - left, "bonus": side.bonus_actions,
			"max_bonus": load("res://resources/balance/balance_config.gd").current().bonus_actions_per_combat}


func _write_result(error: String) -> void:
	_summary["wire_leaks"] = _wire_leaks
	_summary["error"] = error
	_summary["states"] = _states
	_summary["rolls"] = _rolls
	_summary["used"] = _used
	_summary["save_after"] = _save_hash()
	_summary.get_or_add("save_before", "")
	_summary.get_or_add("result_text", "")
	_summary.get_or_add("arena", {})
	var file := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(_summary))
	file.close()
	_summary["done"] = true


# --- Jogadas ---

func _use(what: String) -> void:
	_used[what] = int(_used.get(what, 0)) + 1


func _drive() -> void:
	if Time.get_ticks_msec() - _last_action < ACTION_MSEC:
		return
	if not _combat._is_local_player_turn():
		## Pedido fora da vez: o host tem de ignorar e devolver o estado.
		if _role == "client" and not _sent_out_of_turn and _combat.current_unit != null:
			_sent_out_of_turn = true
			_last_action = Time.get_ticks_msec()
			_combat.net_bridge.send_request({"type": "defend"})
			_use("fora_da_vez")
		return
	_last_action = Time.get_ticks_msec()
	if _combat.round_number != _round_seen:
		_round_seen = _combat.round_number
		_my_turns += 1
		_step = 0
	_step += 1
	_play()


func _play() -> void:
	var me: Object = _combat.current_unit
	var foe: Object = _combat.units[1 if _combat.units[0] == me else 0]
	if _role == "client" and not _sent_garbage:
		_sent_garbage = true
		for garbage: Variant in ["lixo", 7, {"type": "use_item"}, {"type": "swap"}, {"type": "move", "cell": [999, 0]},
				{"type": "move", "cell": "x"}, {"type": "move", "cell": [1.5, 2]}, {"type": "technique", "cell": [0, 0], "attack_index": 99},
				{"type": "basic_attack"}, {"type": "pass", "actor": 0}, {"type": "use_item", "item_id": "peixe_na_brasa"},
				{"type": "use_item", "item_id": 5}, {"type": "swap", "bench_index": 9}, {"type": "swap", "bench_index": "0"}]:
			_combat.net_bridge.send_request(garbage)
		_combat._client_can_act = false
		_use("malformado")
		return
	## Pela bolsa de verdade: abrir e escolher, como o jogador.
	if not _item_done:
		_item_done = true
		_combat._open_combat_bag()
		var bag: CanvasLayer = _combat._combat_bag
		_use("use_item")
		bag._on_item_row_pressed(bag.combat_inventory.healing_items[0])
		return
	if not _swap_done:
		_swap_done = true
		_combat._open_combat_bag()
		var bag: CanvasLayer = _combat._combat_bag
		_use("swap")
		bag._on_creature_swap_pressed(bag.bench_creatures[0])
		return
	if _role == "host" and _my_turns == 2 and not _effects_done:
		_effects_done = true
		_add_effects()
	if _step > 6:
		_act(&"defend")
		return
	## Partida longa demais: o cliente tenta fugir.
	if _my_turns > 9 and _role == "client":
		_act(&"flee")
		return
	if _my_turns == 1:
		match _step:
			1:
				_move_toward(foe.grid_pos)
			2:
				_act(&"undo_move")
			3:
				_move_toward(foe.grid_pos)
			_:
				_act(&"defend")
		return
	if _my_turns == 2:
		var tree := _adjacent_tree(me.grid_pos)
		if tree.x >= 0:
			_act(&"attack_tree", {"cell": tree})
		elif _step == 1 and not _combat.trees.is_empty():
			_move_toward(_nearest_tree(me.grid_pos))
		else:
			_act(&"ability", {"cell": me.grid_pos})
		return
	if _step == 1 and _distance(me.grid_pos, foe.grid_pos) > 1:
		_move_toward(foe.grid_pos)
		return
	## Rodízio: área, Técnica, habilidade e básico, conforme alcance e recurso.
	var distance := _distance(me.grid_pos, foe.grid_pos)
	for offset in 4:
		match (_my_turns + offset + 1) % 4:
			0, 1:
				var wants_area := (_my_turns + offset + 1) % 4 == 0
				for i in me.creature.attacks.size():
					var attack: Resource = me.creature.attacks[i]
					if attack.is_area_effect != wants_area or distance > attack.range_squares \
							or not _combat.controller.has_enough_resource(me, attack.cost_type, attack.cost_amount):
						continue
					if wants_area:
						_act(&"area_attack", {"attack_index": i})
					else:
						_act(&"technique", {"cell": foe.grid_pos, "attack_index": i})
					return
			2:
				var ability: Resource = me.creature.special_ability
				if _my_turns < 6 and ability != null and distance <= ability.range_squares:
					_act(&"ability", {"cell": foe.grid_pos})
					return
			3:
				if distance <= 1:
					_act(&"basic_attack", {"cell": foe.grid_pos})
					return
	_act(&"defend")


## Só no host, que é quem manda: guardas, efeito negativo, veneno e modificador
## nas duas criaturas, sem rolagem de resistência.
func _add_effects() -> void:
	var catalog: GDScript = load("res://resources/effect_catalog/effect_catalog.gd")
	for i in 2:
		var unit: Object = _combat.units[i]
		_combat.controller.effects.apply_catalog_effect(unit, unit, catalog.Kind.ACELERACAO, 1, 6)
		_combat.controller.effects.apply_catalog_effect(unit, unit, catalog.Kind.REGENERACAO, 2, 6)
		unit.apply_modifier(3, -1, 6)
		unit.active_negative_effect = {"kind": catalog.Kind.LENTIDAO, "turns_left": 6, "magnitude": 1, "source": _combat.units[1 - i]}
	_combat._push_state()


func _act(type: StringName, extra: Dictionary = {}) -> void:
	_use(String(type))
	_combat._request(type, extra)


func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _move_toward(target: Vector2i) -> void:
	var me: Object = _combat.current_unit
	var remaining: int = me.effective_movement() - _combat.movement_used_this_turn
	var best: Vector2i = me.grid_pos
	var best_distance := 999
	for pos: Vector2i in _combat.valid_cells:
		if _combat.state.is_movement_blocked(pos) or _combat.state.unit_at(pos) != null or _distance(me.grid_pos, pos) > remaining:
			continue
		if _distance(pos, target) < best_distance:
			best = pos
			best_distance = _distance(pos, target)
	if best == me.grid_pos:
		_act(&"defend")
	else:
		_act(&"move", {"cell": best})


func _nearest_tree(from: Vector2i) -> Vector2i:
	var best: Vector2i = _combat.trees.keys()[0]
	for pos: Vector2i in _combat.trees:
		if _distance(from, pos) < _distance(from, best):
			best = pos
	return best


func _adjacent_tree(from: Vector2i) -> Vector2i:
	for pos: Vector2i in _combat.trees:
		if _combat.state.is_standing_tree(pos) and _distance(from, pos) <= 1:
			return pos
	return Vector2i(-1, -1)
