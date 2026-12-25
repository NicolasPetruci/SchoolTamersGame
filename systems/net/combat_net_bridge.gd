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

## Comandos que o cliente pode pedir. Aluno e reações ficam de fora até a 8.5;
## "pass" é interno.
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


# --- Pedido do cliente ---

## Pedido cru -> comando do controlador, ou {} se não vale. Só passa o que é da
## lista, com o tipo e os limites de cada campo conferidos; campo desconhecido
## (ai_reason, actor...) é descartado, e o `actor` é sempre a unidade da vez do
## host. Alcance, recurso e célula ocupada são regra do controlador.
static func sanitize_command(raw: Variant, state: CombatState, sender_side: int) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var unit := state.current_unit
	if unit == null or unit.team != sender_side or unit.is_helper:
		return {}
	var raw_type: Variant = raw.get("type")
	if not (raw_type is String or raw_type is StringName):
		return {}
	var type := StringName(raw_type)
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
		var item_id: Variant = raw.get("item_id")
		if not (item_id is String or item_id is StringName) or item_id.length() > MAX_ID_LENGTH:
			return {}
		var stack := side.stack_of(StringName(item_id))
		if stack == null or not stack.item is HealingItemData or side.bonus_actions <= 0 or not state.items_allowed:
			return {}
		extra["item_id"] = StringName(item_id)
	if type == &"swap":
		var bench_index: Variant = raw.get("bench_index")
		if typeof(bench_index) != TYPE_INT or bench_index < 0 or bench_index >= side.bench.size() or side.bonus_actions <= 0:
			return {}
		if not state.is_eligible_substitute(side.bench[bench_index], unit.team):
			return {}
		extra["bench_index"] = bench_index
	return CombatController.command(type, state.index_of(unit), extra)


# --- Estado ---

## Lado vencedor (0 ou 1), ou -1 com a luta em andamento. Se os dois caem na
## mesma ação (reflexo), vence quem agiu, como o solo dá a vitória antes da
## derrota. Fugir conta como sair de campo, ou seja, derrota de quem fugiu.
static func winner_side(state: CombatState) -> int:
	var standing := {}
	for u in state.units:
		if u.is_alive():
			standing[u.team] = true
	if standing.has(HOST_SIDE) and standing.has(CLIENT_SIDE):
		return -1
	if standing.has(HOST_SIDE):
		return HOST_SIDE
	if standing.has(CLIENT_SIDE):
		return CLIENT_SIDE
	return state.current_unit.team if state.current_unit != null else HOST_SIDE


## Estado completo, não diferencial: uma mensagem repetida ou perdida não
## desalinha os dois lados. Vai tudo o que a tela mostra ou usa para calcular.
## De cada lado só a criatura em campo (com a ficha dela) e quantas restam; a
## bolsa, o banco e as ações bônus são só os de `viewer`, quem recebe.
## `notice` é o motivo de uma recusa, [chave, argumentos], só dele também.
static func serialize_state(state: CombatState, log_lines: Array[String], awaiting: bool, winner: int,
		viewer: int = CLIENT_SIDE, notice: Array = []) -> Dictionary:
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
		"own": _private_side(state.side_state(viewer), viewer),
		"notice": notice.duplicate(true),
		"log": log_lines.duplicate(),
		"awaiting": awaiting,
		"winner": winner,
	}


static func _private_side(side: CombatState.SideState, viewer: int) -> Dictionary:
	var bench := []
	for creature in side.bench:
		var data := _resources(creature)
		data["slot"] = side.slot_of(creature)
		bench.append(data)
	var out := []
	for creature: CreatureData in side.creatures_out:
		out.append(side.slot_of(creature))
	return {"side": viewer, "bonus": side.bonus_actions, "bag": pack_items(side.bag), "bench": bench, "out": out}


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
