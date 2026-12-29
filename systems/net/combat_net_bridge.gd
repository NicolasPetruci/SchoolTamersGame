class_name CombatNetBridge
extends Node
## Ponte de rede do combate (Story 8.3, arquitetura D1/D2). Filho do combate,
## com o mesmo nome ("NetBridge") nos dois processos, porque o RPC é roteado
## pelo caminho do nó.
##
## O cliente só PEDE (rpc_request); o host valida, resolve pelo mesmo
## CombatController.submit() do solo e MANDA o estado inteiro e as rolagens.
## Pelo fio passam só tipos primitivos, nunca Resource; a seed dos dados não
## vai em mensagem nenhuma.
##
## O que é conversão e validação fica em funções estáticas, testáveis sem rede.

## Só no host: pedido cru do cliente (ainda por validar).
signal request_received(raw: Variant)
## Só no cliente: estado inteiro da luta.
signal state_received(snapshot: Dictionary)
## Só no cliente: uma rolagem, com índices no lugar das unidades.
signal roll_received(data: Dictionary)
## Só no cliente: o golpe ou o erro a mostrar sobre a criatura (Story 9.12).
signal mark_received(data: Dictionary)
## Só no cliente: os relógios do host (CombatController.clock_info, Story 9.13).
signal clock_received(data: Dictionary)

## Comandos da criatura da vez que o cliente pode pedir; "pass" é interno. Os do
## aluno e a troca obrigatória têm saneamento próprio.
const ACCEPTED_TYPES: Array[StringName] = [&"basic_attack", &"technique", &"area_attack",
		&"ability", &"defend", &"move", &"undo_move", &"attack_tree", &"flee", &"use_item", &"swap"]
const CELL_TYPES: Array[StringName] = [&"basic_attack", &"technique", &"ability", &"move", &"attack_tree"]
const ATTACK_TYPES: Array[StringName] = [&"technique", &"area_attack"]
## Lado 0 = host, lado 1 = cliente, nos dois processos.
const HOST_SIDE := CombatState.TEAM_PLAYER
const CLIENT_SIDE := CombatState.TEAM_ENEMY
## Nome vindo do outro lado é cortado aqui (vai para o log e a HUD).
const MAX_NAME_LENGTH := 32
## Id de item maior que isto nem é procurado na bolsa.
const MAX_ID_LENGTH := 64
## Teto folgado de uma pilha no PvP. O save não limita a pilha, então o
## excedente é cortado ao montar o time: o limite de ações bônus é bem menor.
const MAX_ITEM_QUANTITY := 999

var remote_peer_id: int = -1


# --- Transporte ---

func send_request(action: Variant) -> void:
	if _can_send():
		rpc_request.rpc_id(remote_peer_id, action)


func send_state(snapshot: Dictionary) -> void:
	if _can_send():
		rpc_state.rpc_id(remote_peer_id, snapshot)


func send_roll(data: Dictionary) -> void:
	if _can_send():
		rpc_roll.rpc_id(remote_peer_id, data)


func send_mark(data: Dictionary) -> void:
	if _can_send():
		rpc_mark.rpc_id(remote_peer_id, data)


func send_clock(data: Dictionary) -> void:
	if _can_send():
		rpc_clock.rpc_id(remote_peer_id, data)


## Sem conexão (o outro lado caiu) a mensagem some em silêncio; quem trata a
## queda é a cena da partida.
func _can_send() -> bool:
	return is_inside_tree() and multiplayer.multiplayer_peer != null and remote_peer_id in multiplayer.get_peers()


## Variant de propósito: um pedido com o tipo errado é recusado pela validação,
## em vez de virar erro de RPC.
@rpc("any_peer", "call_remote", "reliable")
func rpc_request(raw: Variant) -> void:
	if multiplayer.get_remote_sender_id() != remote_peer_id:
		return
	request_received.emit(raw)


@rpc("authority", "call_remote", "reliable")
func rpc_state(snapshot: Dictionary) -> void:
	state_received.emit(snapshot)


@rpc("authority", "call_remote", "reliable")
func rpc_roll(data: Dictionary) -> void:
	roll_received.emit(data)


@rpc("authority", "call_remote", "reliable")
func rpc_mark(data: Dictionary) -> void:
	mark_received.emit(data)


@rpc("authority", "call_remote", "reliable")
func rpc_clock(data: Dictionary) -> void:
	clock_received.emit(data)


# --- Pedido do cliente ---

## Pedido cru -> comando do controlador, ou {} se não vale. Só passa o que é da
## lista, com o tipo e os limites de cada campo conferidos; campo desconhecido
## (ai_reason, actor, side...) é descartado, o lado é sempre o de quem mandou e o
## `actor` é sempre a unidade da vez do host. Alcance, recurso e célula ocupada
## da criatura são regra do controlador. Intervir, reação e troca obrigatória
## (Story 8.5) valem fora da vez; `window` é a janela aberta no controlador
## (CombatController.window_info).
static func sanitize_command(raw: Variant, state: CombatState, sender_side: int, window: Dictionary = {}) -> Dictionary:
	if not raw is Dictionary or sender_side < 0 or sender_side > 1:
		return {}
	var raw_type: Variant = raw.get("type")
	if not (raw_type is String or raw_type is StringName):
		return {}
	var type := StringName(raw_type)
	match type:
		CombatController.STUDENT_ACTION:
			return _sanitize_student_action(raw, state, sender_side)
		CombatController.STUDENT_REACTION:
			return _sanitize_reaction(raw, sender_side, window)
		CombatController.FORCED_SWAP:
			return _sanitize_forced_swap(raw, state, sender_side)
	var unit := state.current_unit
	if unit == null or unit.team != sender_side or unit.is_helper:
		return {}
	if not ACCEPTED_TYPES.has(type):
		return {}
	var extra := {}
	if CELL_TYPES.has(type):
		var cell: Variant = raw.get("cell")
		if not cell is Array or cell.size() != 2 or typeof(cell[0]) != TYPE_INT or typeof(cell[1]) != TYPE_INT:
			return {}
		var pos := Vector2i(clampi(cell[0], -1, state.grid_size.x), clampi(cell[1], -1, state.grid_size.y))
		if pos != Vector2i(cell[0], cell[1]) or not state.is_valid_cell(pos):
			return {}
		## A tela não deixa mirar em si com Técnica; o controlador não confere.
		if type == &"technique" and state.unit_at(pos) == unit:
			return {}
		extra["cell"] = pos
	if ATTACK_TYPES.has(type):
		var index: Variant = raw.get("attack_index")
		if typeof(index) != TYPE_INT or index < 0 or index >= unit.creature.attacks.size():
			return {}
		extra["attack_index"] = index
	## Item e troca (Story 8.4): só o id e a posição, resolvidos na bolsa e no
	## banco do lado de quem pede. O alvo é sempre a própria criatura em campo.
	var side := state.side_state(unit.team)
	if type == &"use_item":
		var stack := _usable_stack(raw.get("item_id"), state, side)
		if stack == null:
			return {}
		extra["item_id"] = stack.item.id
	if type == &"swap":
		var bench_index := _bench_index(raw.get("bench_index"), state, unit.team)
		if bench_index < 0 or side.bonus_actions <= 0:
			return {}
		extra["bench_index"] = bench_index
	return CombatController.command(type, state.index_of(unit), extra)


## Comando da criatura da vez que saiu num turno que já passou (o estouro cruzou
## com ele no caminho). Sem o número, vale a regra de sempre.
static func is_stale(raw: Variant, turn_serial: int) -> bool:
	if not raw is Dictionary or not raw.has("turn") or not raw.get("type") is String:
		return false
	return ACCEPTED_TYPES.has(StringName(raw.type)) and (typeof(raw.turn) != TYPE_INT or raw.turn != turn_serial)


static func _is_short_text(value: Variant) -> bool:
	return (value is String or value is StringName) and value.length() <= MAX_ID_LENGTH


## A pilha de cura que o lado pode usar agora, ou null.
static func _usable_stack(item_id: Variant, state: CombatState, side: CombatState.SideState) -> ItemStackData:
	if not _is_short_text(item_id) or side.bonus_actions <= 0 or not state.items_allowed:
		return null
	var stack := side.stack_of(StringName(item_id))
	return stack if stack != null and stack.item is HealingItemData else null


## A posição no banco, se for de uma substituta elegível; senão -1.
static func _bench_index(value: Variant, state: CombatState, team: int) -> int:
	var bench := state.side_state(team).bench
	if typeof(value) != TYPE_INT or value < 0 or value >= bench.size() or not state.is_eligible_substitute(bench[value], team):
		return -1
	return value


## Intervir: o aluno de quem pede, com a ação livre, e a escolha inteira válida
## (skill ativa dele e paga, alvo vivo do outro lado, item da bolsa dele).
static func _sanitize_student_action(raw: Dictionary, state: CombatState, side: int) -> Dictionary:
	if not state.has_student(side) or not state.student_action_ready(side):
		return {}
	var raw_action: Variant = raw.get("action")
	if not _is_short_text(raw_action):
		return {}
	var action := StringName(raw_action)
	var student := state.side_state(side).student
	var ally := state.side_unit(side)
	var ally_ok := ally != null and ally.is_alive()
	var extra := {}
	var needs_target := false
	match action:
		CombatController.STUDENT_ATTACK:
			needs_target = true
		CombatController.STUDENT_SKILL:
			var raw_skill: Variant = raw.get("skill_id")
			if not _is_short_text(raw_skill):
				return {}
			var skill_id := StringName(raw_skill)
			if not student.active_skill_ids().has(skill_id) or not ContentDB.has_student_skill(skill_id):
				return {}
			var skill: StudentSkillData = ContentDB.student_skill(skill_id)
			if skill.kind != StudentSkillData.Kind.ATIVA or not CombatController.student_can_pay(student, skill):
				return {}
			match skill.effect:
				StudentSkillData.Effect.ATAQUE:
					needs_target = true
				StudentSkillData.Effect.CURA_PERCENTUAL:
					if not ally_ok or CombatController.student_heal_target_full(ally):
						return {}
				_:
					## O Encanto continua só contra selvagens.
					return {}
			extra["skill_id"] = skill_id
		CombatController.STUDENT_ITEM:
			var stack := _usable_stack(raw.get("item_id"), state, state.side_state(side))
			if stack == null or not ally_ok:
				return {}
			extra["item"] = stack
		_:
			return {}
	if needs_target:
		var target: Variant = raw.get("target")
		if typeof(target) != TYPE_INT or target < 0 or target >= state.units.size():
			return {}
		if not state.units[target].is_alive() or state.units[target].team == side:
			return {}
		extra["target"] = target
	return CombatController.student_command(side, action, extra)


## Reação: só com a janela aberta para quem pede, para o número dela, e (se
## aceita) com uma das opções.
static func _sanitize_reaction(raw: Dictionary, side: int, window: Dictionary) -> Dictionary:
	if window.is_empty() or window.side != side:
		return {}
	var id: Variant = raw.get("window")
	var accept: Variant = raw.get("accept")
	if typeof(id) != TYPE_INT or id != window.id or typeof(accept) != TYPE_BOOL:
		return {}
	var skill_id := &""
	if accept:
		var raw_skill: Variant = raw.get("skill_id")
		if not _is_short_text(raw_skill) or not window.options.has(StringName(raw_skill)):
			return {}
		skill_id = StringName(raw_skill)
	return CombatController.reaction_command(side, skill_id, accept, id)


static func _sanitize_forced_swap(raw: Dictionary, state: CombatState, side: int) -> Dictionary:
	## Só com a criatura do lado fora de campo: troca de pé é a da bolsa.
	var unit := state.side_unit(side)
	if unit == null or unit.is_alive():
		return {}
	var index := _bench_index(raw.get("bench_index"), state, side)
	if index < 0:
		return {}
	return CombatController.forced_swap_command(side, index)


# --- Estado ---

## Lado vencedor (0 ou 1), ou -1 com a luta em andamento (a regra é do estado).
static func winner_side(state: CombatState) -> int:
	return state.winner_side()


## O que o host está esperando, para o `viewer`: os lados que escolhem a
## substituta e a janela de reação. Das opções e do relógio só o dono sabe; o
## outro recebe apenas o lado.
static func flow_of(controller: CombatController, viewer: int = CLIENT_SIDE) -> Dictionary:
	var window := {}
	var info := controller.window_info()
	if not info.is_empty():
		window = {"side": info.side}
		if info.side == viewer:
			window["id"] = info.id
			window["left"] = info.left
			window["limit"] = info.limit
			window["options"] = info.options.map(func(id: StringName) -> String: return String(id))
			window["triggers"] = info.triggers.map(func(trigger: Dictionary) -> Dictionary: return trigger_data(trigger))
	var clock := controller.clock_info()
	## O estouro da reação é só de quem tinha a janela.
	var expired: Dictionary = clock.get("expired", {})
	if expired.get("kind", "") == "reaction" and expired.side != viewer:
		clock["expired"] = {"n": expired.n, "side": expired.side, "kind": ""}
	return {"swap": Array(controller.swap_waiting()), "window": window, "clock": clock}


## O motivo do gatilho, só com os nomes que o prompt mostra.
static func trigger_data(trigger: Dictionary) -> Dictionary:
	var ctx: Dictionary = trigger.get("ctx", {})
	var attacker := ctx.get("attacker") as CombatUnit
	var attack := ctx.get("attack") as AttackData
	return {
		"trigger": String(trigger.get("trigger", &"")),
		"enemy": attacker.creature.creature_name if attacker != null else "",
		"attack": attack.attack_name if attack != null else "",
	}


## Estado completo, não diferencial: uma mensagem repetida ou perdida não
## desalinha os dois lados. Vai tudo o que a tela mostra ou usa para calcular.
## De cada lado só a criatura em campo (com a ficha dela), quantas restam e o que
## o solo mostra do aluno (nome e se já agiu); a bolsa, o banco, as ações bônus e
## os recursos do aluno são só os de `viewer`, quem recebe.
## `notice` é o motivo de uma recusa, [chave, argumentos], só dele também.
## `flow` é o flow_of() (espera, janela e relógios).
static func serialize_state(state: CombatState, log_lines: Array[String], awaiting: bool, winner: int,
		viewer: int = CLIENT_SIDE, notice: Array = [], flow: Dictionary = {}) -> Dictionary:
	var units := []
	for u in state.units:
		var guards := []
		for guard in u.active_guards:
			guards.append(_effect_triple(guard))
		var negative := []
		if u.active_negative_effect != null:
			negative = _effect_triple(u.active_negative_effect)
			var source: Variant = u.active_negative_effect.get("source")
			negative.append(state.index_of(source) if source is CombatUnit else -1)
		var data := _resources(u.creature)
		data.merge({
			"slot": state.side_state(u.team).slot_of(u.creature),
			"sheet": SaveSerializer.creature_to_dict(u.creature),
			"pos": _cell_pair(u.grid_pos),
			"fled": u.has_fled,
			"defending": u.is_defending,
			"guards": guards,
			"negative": negative,
			"temp_defenses": u.temp_defenses.map(func(defense: DefenseData) -> int: return int(defense.kind)),
			"modifiers": u.modifier_list(),
			"stunned": u.stunned_turns,
			"poison": [u.poison_turns, u.poison_damage],
			"regen": [u.regen_turns, u.regen_amount],
			"dodges": u.dodges_remaining,
			"hinder": u.hit_penalty,
			"rage": u.rage_bonus_percent,
		})
		units.append(data)
	var obstacles := []
	for pos: Vector2i in state.terrain_obstacles:
		obstacles.append([pos.x, pos.y, state.terrain_obstacles[pos]])
	var trees := []
	for pos: Vector2i in state.trees:
		var tree: Dictionary = state.trees[pos]
		trees.append([pos.x, pos.y, tree.hp, tree.max_hp, tree.fallen])
	return {
		"units": units,
		"obstacles": obstacles,
		"trees": trees,
		"current": state.index_of(state.current_unit) if state.current_unit != null else -1,
		"movement_used": state.movement_used_this_turn,
		"turn_start": _cell_pair(state.turn_start_pos),
		"round": state.round_number,
		"reserves": [state.side_state(HOST_SIDE).reserve_count(), state.side_state(CLIENT_SIDE).reserve_count()],
		"fled": [state.side_state(HOST_SIDE).fled, state.side_state(CLIENT_SIDE).fled],
		"students": [_public_student(state, HOST_SIDE), _public_student(state, CLIENT_SIDE)],
		"own": _private_side(state, viewer),
		"swap": flow.get("swap", []).duplicate(),
		"window": flow.get("window", {}).duplicate(true),
		"clock": flow.get("clock", {}).duplicate(true),
		"notice": notice.duplicate(true),
		"log": log_lines.duplicate(),
		"awaiting": awaiting,
		"winner": winner,
	}


## O que os dois veem do aluno de um lado; {} sem aluno.
static func _public_student(state: CombatState, side: int) -> Dictionary:
	if not state.has_student(side):
		return {}
	return {"name": state.side_state(side).student.student_name, "acted": not state.student_action_ready(side)}


static func _private_side(state: CombatState, viewer: int) -> Dictionary:
	var side := state.side_state(viewer)
	var student := {}
	if side.student != null:
		student = {"vida": _stat_pair(side.student.vida), "vigor": _stat_pair(side.student.vigor), "energy": _stat_pair(side.student.energia)}
	var bench := []
	for creature in side.bench:
		var data := _resources(creature)
		data["slot"] = side.slot_of(creature)
		bench.append(data)
	var out := []
	for creature: CreatureData in side.creatures_out:
		out.append(side.slot_of(creature))
	return {"side": viewer, "bonus": side.bonus_actions, "bag": pack_items(side.bag), "bench": bench, "out": out, "student": student}


## Só no cliente: copia o estado do host, sem calcular regra nenhuma. As
## unidades estão na mesma ordem nos dois lados; a altura das pedras vem da
## arena gerada pela seed. A criatura que entra é montada pela ficha recebida;
## as do próprio time já estão no roster.
static func apply_state(state: CombatState, snapshot: Dictionary) -> void:
	var units: Array = snapshot.units
	var count := mini(units.size(), state.units.size())
	for i in count:
		var data: Dictionary = units[i]
		var u := state.units[i]
		var side := state.side_state(u.team)
		var creature: CreatureData = side.roster.get(data.slot)
		if creature == null:
			creature = SaveSerializer.creature_from_dict(data.sheet)
			if creature != null:
				side.roster[data.slot] = creature
		if creature != null:
			u.creature = creature
		_apply_resources(u.creature, data)
		u.grid_pos = Vector2i(data.pos[0], data.pos[1])
		u.has_fled = data.fled
		u.is_defending = data.defending
		u.active_guards.clear()
		for guard: Array in data.guards:
			u.add_guard(guard[0], guard[1], guard[2])
		u.temp_defenses.clear()
		for kind: int in data.temp_defenses:
			var defense := DefenseData.new()
			defense.kind = kind as DefenseData.Kind
			u.temp_defenses.append(defense)
		u.set_modifier_list(data.modifiers)
		u.stunned_turns = data.stunned
		u.poison_turns = data.poison[0]
		u.poison_damage = data.poison[1]
		u.regen_turns = data.regen[0]
		u.regen_amount = data.regen[1]
		u.dodges_remaining = data.dodges
		u.hit_penalty = data.hinder
		u.rage_bonus_percent = data.rage
	## Depois de todas montadas: o efeito aponta para quem o aplicou.
	for i in count:
		var negative: Array = units[i].negative
		state.units[i].active_negative_effect = null if negative.is_empty() else {"kind": negative[0],
				"turns_left": negative[1], "magnitude": negative[2], "source": _unit_of(state, negative[3])}
	_apply_private(state, snapshot)
	_apply_students(state, snapshot)
	state.terrain_obstacles.clear()
	for entry: Array in snapshot.obstacles:
		state.terrain_obstacles[Vector2i(entry[0], entry[1])] = entry[2]
	state.trees.clear()
	for entry: Array in snapshot.trees:
		state.trees[Vector2i(entry[0], entry[1])] = {"hp": entry[2], "max_hp": entry[3], "fallen": entry[4]}
	var index: int = snapshot.current
	state.current_unit = state.units[index] if index >= 0 and index < state.units.size() else null
	state.movement_used_this_turn = snapshot.movement_used
	state.turn_start_pos = Vector2i(snapshot.turn_start[0], snapshot.turn_start[1])
	state.round_number = snapshot.round


## O meu banco, na ordem do host (o pedido de troca leva a posição nele), a
## minha bolsa e, do outro, só a contagem.
static func _apply_private(state: CombatState, snapshot: Dictionary) -> void:
	var own: Dictionary = snapshot.own
	var side := state.side_state(own.side)
	side.bonus_actions = own.bonus
	side.bag = read_items(own.bag)
	side.bench.clear()
	for data: Dictionary in own.bench:
		var creature: CreatureData = side.roster.get(data.slot)
		if creature != null:
			_apply_resources(creature, data)
			side.bench.append(creature)
	side.creatures_out.clear()
	for slot: int in own.out:
		if side.roster.has(slot):
			side.creatures_out[side.roster[slot]] = true
	var other: int = CLIENT_SIDE if own.side == HOST_SIDE else HOST_SIDE
	state.side_state(other).hidden_reserves = snapshot.reserves[other]


## Dos alunos: os recursos do meu e, dos dois, se a ação da rodada está livre.
static func _apply_students(state: CombatState, snapshot: Dictionary) -> void:
	var own: Dictionary = snapshot.own
	var mine := state.side_state(own.side).student
	if mine != null and not own.student.is_empty():
		_apply_stat(mine.vida, own.student.vida)
		_apply_stat(mine.vigor, own.student.vigor)
		_apply_stat(mine.energia, own.student.energy)
	for side in 2:
		state.side_state(side).fled = snapshot.fled[side]
		var data: Dictionary = snapshot.students[side]
		if not data.is_empty() and state.has_student(side):
			state.student_action_available[side] = not data.acted


## Vida, vigor e energias atuais, como [atual, máximo].
static func _resources(creature: CreatureData) -> Dictionary:
	var energy := {}
	for key in SaveSerializer.ENERGY_KEYS:
		energy[key] = _stat_pair(creature.energia.get(key))
	return {"vida": _stat_pair(creature.vida), "vigor": _stat_pair(creature.vigor), "energy": energy}


static func _apply_resources(creature: CreatureData, data: Dictionary) -> void:
	_apply_stat(creature.vida, data.vida)
	_apply_stat(creature.vigor, data.vigor)
	for key in SaveSerializer.ENERGY_KEYS:
		_apply_stat(creature.energia.get(key), data.energy[key])


static func _cell_pair(pos: Vector2i) -> Array:
	return [pos.x, pos.y]


static func _stat_pair(stat: Stat) -> Array:
	return [stat.current_value, stat.max_value]


static func _apply_stat(stat: Stat, pair: Array) -> void:
	stat.max_value = pair[1]
	stat.current_value = pair[0]


static func _effect_triple(effect: Dictionary) -> Array:
	return [int(effect.kind), int(effect.turns_left), int(effect.magnitude)]


# --- Rolagens ---

## Registro do CombatEvents.roll_made sem objetos: unidade vira índice em
## state.units (-1 = nenhuma).
static func pack_roll(roll: Dictionary, state: CombatState) -> Dictionary:
	var data := roll.duplicate()
	for key in ["actor", "target"]:
		data[key] = state.index_of(roll[key]) if roll.get(key) != null else -1
	var against: Dictionary = roll.get("against", {}).duplicate()
	if against.has("actor"):
		against["actor"] = state.index_of(against.actor) if against.actor != null else -1
	data["against"] = against
	return data


static func unpack_roll(data: Dictionary, state: CombatState) -> Dictionary:
	var roll := data.duplicate()
	for key in ["actor", "target"]:
		roll[key] = _unit_of(state, data.get(key, -1))
	var against: Dictionary = data.get("against", {}).duplicate()
	if against.has("actor"):
		against["actor"] = _unit_of(state, against.actor)
	roll["against"] = against
	return roll


static func _unit_of(state: CombatState, index: int) -> CombatUnit:
	return state.units[index] if index >= 0 and index < state.units.size() else null


# --- Times ---

## A bolsa que vai com o time: só o que a bolsa de combate usa (itens de cura do
## catálogo, com quantidade), como {"id", "quantity"}, sem repetir id.
static func pack_items(stacks: Array[ItemStackData]) -> Array:
	var totals := {}
	for stack in stacks:
		if stack == null or stack.quantity <= 0 or not stack.item is HealingItemData or not ContentDB.has_item(stack.item.id):
			continue
		totals[stack.item.id] = mini(MAX_ITEM_QUANTITY, int(totals.get(stack.item.id, 0)) + stack.quantity)
	var out := []
	for id: StringName in totals:
		out.append({"id": String(id), "quantity": totals[id]})
	return out


## Pilhas novas a partir do que foi conferido pelo TeamValidator ou mandado pelo
## host; o que não for item de cura do catálogo fica de fora.
static func read_items(raw: Variant) -> Array[ItemStackData]:
	var stacks: Array[ItemStackData] = []
	if not raw is Array:
		return stacks
	for entry: Variant in raw:
		if not entry is Dictionary or not ContentDB.has_item(StringName(entry.get("id", ""))):
			continue
		var item := ContentDB.item(StringName(entry.id))
		if not item is HealingItemData:
			continue
		var stack := ItemStackData.new()
		stack.item = item
		stack.quantity = int(entry.get("quantity", 0))
		stacks.append(stack)
	return stacks


static func pack_team(creatures: Array[CreatureData]) -> Array:
	var team := []
	for creature in creatures:
		team.append(SaveSerializer.creature_to_dict(creature))
	return team


## Abre um time recebido pela rede, em cópias novas e com vida, vigor e
## energias cheios: o estado do save não dá vantagem. Qualquer criatura que não
## abre recusa o time inteiro (devolve vazio). Nível, atributos e o resto são
## conferidos antes, pelo TeamValidator.
static func read_team(raw: Variant) -> Array[CreatureData]:
	var team: Array[CreatureData] = []
	if not raw is Array or raw.is_empty() or raw.size() > InventoryData.MAX_TAMED_CREATURES:
		return team
	for entry: Variant in raw:
		if not entry is Dictionary:
			return []
		var creature := SaveSerializer.creature_from_dict(entry)
		if creature == null or creature.vida.max_value <= 0:
			return []
		creature.creature_name = creature.creature_name.strip_escapes().left(MAX_NAME_LENGTH)
		creature.vida.current_value = creature.vida.max_value
		creature.vigor.current_value = creature.vigor.max_value
		for key in SaveSerializer.ENERGY_KEYS:
			var stat: Stat = creature.energia.get(key)
			stat.current_value = stat.max_value
		team.append(creature)
	return team
