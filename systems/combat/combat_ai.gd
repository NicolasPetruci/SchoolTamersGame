class_name CombatAI
extends RefCounted
## IA dos inimigos (Story 1.9, FR11; D2/D12: regras simples, sem behavior
## tree). Só DECIDE: devolve comandos que a cena manda pelo mesmo
## `controller.submit()` do jogador. Não rola dado (a ordem de rolagens do
## resto do combate não muda).
##
## Em etapas, uma por chamada de `next_command` (cada comando que não encerra
## o turno, ex.: mover, devolve a vez à IA):
##   0. alvo (Provocar > inimigo visível mais próximo que ela consegue ferir)
##      e terreno alto colado ao alvo, se alcançável neste turno;
##   1. perseguir até colar (ou atacar a árvore no caminho), a não ser que uma
##      Técnica/Magia que vale mais que o básico já alcance o alvo;
##   3. atacar: Técnica/Magia quando o dano esperado vence o do básico,
##      senão o básico colado; sem conseguir colar, a melhor Técnica/Magia no
##      alcance que cause dano (em vez de passar); de novo nesta etapa =
##      comando recusado → passa.

const Loc := preload("res://common/loc.gd")
## Quantos passos a mais (sobre a distancia direta) a IA aceita andar a mais
## pra contornar um obstaculo antes de preferir atacar uma arvore no caminho.
const AI_DETOUR_ALLOWANCE := 2
const INVALID_CELL := Vector2i(-1, -1)
## `best_attack` sem Técnica/Magia melhor que o básico.
const BASIC := -1

## Referência fraca: o controlador guarda esta instância (ver CombatEffects).
var _controller_ref: WeakRef
var _controller: CombatController:
	get:
		var controller: CombatController = _controller_ref.get_ref()
		assert(controller != null, "CombatAI usado depois do seu CombatController ser liberado")
		return controller
var _stage: int = 0
var _target: CombatUnit


func _init(controller: CombatController) -> void:
	_controller_ref = weakref(controller)


## Começo do turno de uma unidade da IA: esquece a decisão anterior.
func begin_turn() -> void:
	_stage = 0
	_target = null


## Próximo comando de `unit` (a unidade da vez).
func next_command(unit: CombatUnit) -> Dictionary:
	var state := _controller.state
	var actor := state.index_of(unit)
	if _stage == 0:
		_stage = 1
		var target := forced_taunt_target(unit)
		if target == null:
			## Pula inimigo imune a ela pela matriz de tipos (golpe daria 0); se
			## todos os visiveis forem imunes, defende em vez de bater a toa.
			target = closest_enemy_of(unit, true)
			if target == null and closest_enemy_of(unit) != null:
				_say(Loc.t("%s nao consegue ferir nenhum inimigo e se defende.") % Loc.t(unit.creature.creature_name))
				return CombatController.command(&"defend", actor)
		if target == null:
			return CombatController.command(&"pass", actor)
		_target = target

		var height_path := find_height_advantage_move(unit, target)
		if not height_path.is_empty():
			return CombatController.command(&"move", actor, {"cell": height_path[height_path.size() - 1], "ai_reason": &"height"})

	var target := _target
	if _stage == 1:
		_stage = 2
		var dist := CombatState.grid_distance(unit.grid_pos, target.grid_pos)
		if dist > 1 and target.is_alive() and best_attack(unit, target) == BASIC:
			var path := bfs_path_to_adjacent(unit.grid_pos, target.grid_pos)
			var detour_is_short := not path.is_empty() and path.size() <= dist + AI_DETOUR_ALLOWANCE

			if not detour_is_short:
				var blocking_tree := find_attackable_tree_towards(unit, target)
				if blocking_tree != INVALID_CELL:
					_say(Loc.t("%s desiste de rodear e ataca a arvore no caminho.") % Loc.t(unit.creature.creature_name))
					return CombatController.command(&"attack_tree", actor, {"cell": blocking_tree})

			if path.is_empty():
				return CombatController.command(&"pass", actor)

			## Movimento efetivo pode ser 0 (Lentidao) — sem o guard, path[-1]
			## teleportaria a IA pro fim do caminho.
			var steps := mini(path.size(), unit.effective_movement() - state.movement_used_this_turn)
			if steps > 0:
				return CombatController.command(&"move", actor, {"cell": path[steps - 1], "ai_reason": &"chase"})

	if _stage >= 3:
		## A última etapa já enviou o comando final e o turno não acabou (o
		## comando foi recusado, ex.: o alvo não está mais na célula): passa a
		## vez em vez de reenviar o mesmo comando para sempre.
		return CombatController.command(&"pass", actor)
	_stage = 3
	if not target.is_alive():
		return CombatController.command(&"pass", actor)
	var adjacent := CombatState.grid_distance(unit.grid_pos, target.grid_pos) <= 1
	var choice := best_attack(unit, target)
	if choice == BASIC and not adjacent:
		## Não chegou a colar (orçamento, Lentidão, desvio): o básico não sai
		## daqui, então qualquer Técnica/Magia no alcance que cause dano serve.
		choice = best_attack(unit, target, false)
	if choice != BASIC:
		if unit.creature.attacks[choice].is_area_effect:
			return CombatController.command(&"area_attack", actor, {"attack_index": choice})
		return CombatController.command(&"technique", actor, {"attack_index": choice, "cell": target.grid_pos})
	if adjacent:
		return CombatController.command(&"basic_attack", actor, {"cell": target.grid_pos})
	return CombatController.command(&"pass", actor)


# --- Técnica / Magia (FR11) ---

## Dano esperado do ataque básico em `target` (sem crítico): o mesmo valor do
## básico, pela conta de tipos/altura/fúria do CombatRules.
func expected_basic_damage(attacker: CombatUnit, target: CombatUnit) -> int:
	var base := CombatRules.basic_damage(CombatController.basic_attack_attribute_value(attacker))
	return _expected(attacker, target, null, base)


## Dano esperado de uma Técnica/Magia em `target`: média do dado + atributo,
## pela conta de tipos (arcano, Defesas, matriz), altura e fúria.
func expected_attack_damage(attacker: CombatUnit, attack: AttackData, target: CombatUnit) -> int:
	var average_die := roundi((attack.damage_dice + 1) / 2.0) if attack.damage_dice > 0 else 0
	var base := CombatRules.technique_damage(average_die, attacker.get_attribute(attack.attribute_used))
	return _expected(attacker, target, attack, base)


## A regra pura direto: o `controller.resolve_damage` aplicaria a fúria do Rei
## do Fim como efeito colateral.
func _expected(attacker: CombatUnit, target: CombatUnit, attack: AttackData, base: int) -> int:
	return CombatRules.resolve_damage(_controller.damage_context(attacker, target, attack, base, false))["damage"]


## Índice em `creature.attacks` da Técnica/Magia que a IA deve usar em
## `target`, ou BASIC. Só conta a que tem recurso e alcança (área: soma nos
## inimigos dentro do raio; ninguém no raio não conta) e cujo dano esperado é
## MAIOR que o do básico em `target` (empate fica com o básico; entre
## Técnicas, com a primeira). Com `against_basic = false`, basta causar dano
## (o básico não está disponível). Provocada, a área só conta se atingir quem
## provocou. Silenciado: só o básico.
func best_attack(attacker: CombatUnit, target: CombatUnit, against_basic: bool = true) -> int:
	if CombatController.is_silenced(attacker):
		return BASIC
	var state := _controller.state
	var taunter := forced_taunt_target(attacker)
	var best := BASIC
	## Criatura alfa (Story 7.1, D12): os ataques exclusivos vêm antes de tudo.
	## Com recurso, alcance e dano, um deles sai mesmo perdendo do básico.
	if attacker.creature.is_alpha:
		against_basic = false
	var best_damage := expected_basic_damage(attacker, target) if against_basic else 0
	var attacks := attacker.creature.attacks
	for i in attacks.size():
		var attack := attacks[i]
		if not CombatController.has_enough_resource(attacker, attack.cost_type, attack.cost_amount):
			continue
		var damage := 0
		if attack.is_area_effect:
			var targets := state.area_targets(attacker, attack.range_squares)
			if targets.is_empty() or (taunter != null and not taunter in targets):
				continue
			for t in targets:
				damage += expected_attack_damage(attacker, attack, t)
		else:
			if CombatState.grid_distance(attacker.grid_pos, target.grid_pos) > attack.range_squares:
				continue
			damage = expected_attack_damage(attacker, attack, target)
		if damage > best_damage:
			best = i
			best_damage = damage
	return best


# --- Alvo ---

## Provocar: se a unidade estiver provocada e quem provocou ainda estiver
## vivo, ela e' forcada a mirar nele em vez do inimigo mais proximo.
func forced_taunt_target(unit: CombatUnit) -> CombatUnit:
	if unit.active_negative_effect == null or unit.active_negative_effect["kind"] != EffectCatalog.Kind.PROVOCAR:
		return null
	var source = unit.active_negative_effect.get("source")
	if source is CombatUnit and source.is_alive():
		return source
	return null


## Ignora unidades invisiveis (Guarda Invisibilidade) como alvo — a IA nao
## consegue mira-las enquanto durar. Com skip_immune, ignora tambem quem e'
## imune a `unit` pela matriz de tipos de criatura.
func closest_enemy_of(unit: CombatUnit, skip_immune: bool = false) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := 9999
	for u in _controller.state.units:
		if u.team != unit.team and u.is_alive() and not u.has_guard(EffectCatalog.Kind.INVISIBILIDADE):
			if skip_immune and CreatureType.attack_multiplier(unit.creature.types, u.creature.types) == 0.0:
				continue
			var d := CombatState.grid_distance(unit.grid_pos, u.grid_pos)
			if d < best_dist:
				best_dist = d
				best = u
	return best


# --- Caminho e terreno ---

## Busca em largura (8 direcoes, custo 1 por celula) evitando obstaculos que
## bloqueiam movimento e celulas ocupadas por outras unidades. Retorna o
## caminho completo (sem contar a celula de partida) ate a celula MAIS
## PROXIMA que fique colada ao alvo, ou um array vazio se nao existir rota.
func bfs_path_to_adjacent(from: Vector2i, target: Vector2i) -> Array[Vector2i]:
	if CombatState.grid_distance(from, target) <= 1:
		return []
	var state := _controller.state

	var came_from := {}
	var visited := {from: true}
	var queue: Array[Vector2i] = [from]
	var goal := INVALID_CELL

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if CombatState.grid_distance(current, target) == 1:
			goal = current
			break
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next_pos := current + Vector2i(dx, dy)
				if not state.is_valid_cell(next_pos) or visited.has(next_pos) or state.is_movement_blocked(next_pos) or state.unit_at(next_pos) != null:
					continue
				visited[next_pos] = true
				came_from[next_pos] = current
				queue.append(next_pos)

	if goal == INVALID_CELL:
		return []

	var path: Array[Vector2i] = []
	var step := goal
	while step != from:
		path.push_front(step)
		step = came_from[step]
	return path


## Mesma busca em largura de bfs_path_to_adjacent, mas mirando numa celula
## EXATA (nao "qualquer uma colada") — usado pra IA subir numa celula
## elevada especifica (ver find_height_advantage_move).
func bfs_path_to_exact_cell(from: Vector2i, destination: Vector2i) -> Array[Vector2i]:
	var state := _controller.state
	if from == destination or state.is_movement_blocked(destination):
		return []
	var occupant := state.unit_at(destination)
	if occupant != null and occupant.grid_pos != from:
		return []

	var came_from := {}
	var visited := {from: true}
	var queue: Array[Vector2i] = [from]
	var found := false

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if current == destination:
			found = true
			break
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next_pos := current + Vector2i(dx, dy)
				if not state.is_valid_cell(next_pos) or visited.has(next_pos) or state.is_movement_blocked(next_pos) or state.unit_at(next_pos) != null:
					continue
				visited[next_pos] = true
				came_from[next_pos] = current
				queue.append(next_pos)

	if not found:
		return []

	var path: Array[Vector2i] = []
	var step := destination
	while step != from:
		path.push_front(step)
		step = came_from[step]
	return path


## Se a IA estiver numa celula MAIS BAIXA que o alvo (desvantagem: -5 pra
## acertar), procura entre as celulas coladas ao alvo uma que neutralize
## (mesma altura) ou inverta (mais alta: +5 e dano dobrado) essa desvantagem,
## e so' considera se der pra alcanca-la dentro do movimento deste turno.
## Prefere a mais alta entre as opcoes alcancaveis. Retorna vazio se a IA ja
## estiver bem posicionada ou se nao achar nenhuma opcao alcancavel — nesse
## caso quem chamou segue com o comportamento normal (perseguir/atacar de
## onde estiver, mesmo em desvantagem).
func find_height_advantage_move(unit: CombatUnit, target: CombatUnit) -> Array[Vector2i]:
	var state := _controller.state
	var target_height := state.height_at(target.grid_pos)
	if state.height_at(unit.grid_pos) >= target_height:
		return []

	var best_path: Array[Vector2i] = []
	var best_height := target_height - 1
	var movement := unit.effective_movement() - state.movement_used_this_turn

	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var candidate := target.grid_pos + Vector2i(dx, dy)
			if not state.is_valid_cell(candidate):
				continue
			var candidate_height := state.height_at(candidate)
			if candidate_height < target_height or candidate_height <= best_height:
				continue

			var path := bfs_path_to_exact_cell(unit.grid_pos, candidate)
			if path.is_empty() or path.size() > movement:
				continue

			best_height = candidate_height
			best_path = path

	return best_path


## Escolhe uma arvore em pe colada a IA pra atacar quando o caminho normal
## esta bloqueado ou e' longo demais. Prioriza uma cuja queda (sentido oposto
## a IA, a mesma regra de CombatController.fell_tree) vai acertar exatamente a celula do
## alvo; na falta de uma "perfeita", qualquer arvore adjacente serve pra
## tentar abrir caminho.
func find_attackable_tree_towards(unit: CombatUnit, target: CombatUnit) -> Vector2i:
	var state := _controller.state
	var fallback := INVALID_CELL
	var to_target := target.grid_pos - unit.grid_pos
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var pos := unit.grid_pos + Vector2i(dx, dy)
			if not state.is_standing_tree(pos):
				continue
			if pos + Vector2i(dx, dy) == target.grid_pos:
				return pos
			## Fallback so considera arvores que nao fiquem no sentido
			## totalmente oposto ao alvo (produto escalar >= 0) — nao faz
			## sentido cortar uma arvore as costas do alvo.
			if fallback == INVALID_CELL and (dx * to_target.x + dy * to_target.y) >= 0:
				fallback = pos
	return fallback


func _say(text: String) -> void:
	_controller._say(text)
