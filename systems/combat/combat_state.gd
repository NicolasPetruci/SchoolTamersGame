class_name CombatState
extends RefCounted
## Estado de regra de uma luta: unidades, ordem de turno, rodada, grade e
## terreno. Só dado e leituras puras; quem muda é o CombatController e o
## CombatArena (geração).
##
## O que é só de tela (modo de mira, câmera, células da UI, linhas de log)
## fica na cena.

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1


## O que é de cada lado da luta (Story 8.4): o solo usa o lado 0, o PvP os
## dois. Os handlers trabalham com o lado da unidade que age.
class SideState:
	## Criaturas fora de campo: a troca pela bolsa põe a ativa aqui e tira uma
	## daqui.
	var bench: Array[CreatureData] = []
	## Toda criatura do lado que esteve em campo nesta luta (no solo, divide o
	## XP). Chave = CreatureData, valor true.
	var creatures_used: Dictionary = {}
	## O lado fugiu (Fugir): no solo a luta acaba como fuga, sem troca
	## obrigatória.
	var fled := false
	## Saíram pelo Portal do Fim (FR14): ficam fora até o fim da luta, mesmo com
	## vida. Chave = CreatureData, valor true.
	var creatures_out: Dictionary = {}
	## Ações bônus da bolsa nesta luta (BalanceConfig.bonus_actions_per_combat).
	var bonus_actions: int = BalanceConfig.current().bonus_actions_per_combat
	## Itens da bolsa nesta luta. No solo é a própria lista do inventário; no
	## PvP é uma cópia, e nada volta para o save.
	var bag: Array[ItemStackData] = []
	## Só no PvP: posição no time -> criatura, para o estado em rede dizer quem
	## está em campo sem mandar a criatura inteira do banco.
	var roster: Dictionary = {}
	## Só no cliente, para o outro lado: o banco dele não vem, só quantas
	## restam. -1 = contar o banco.
	var hidden_reserves := -1
	## Aluno deste lado (Story 2.3, FR16; em rede, Story 8.5); null sem aluno.
	## De propósito NÃO é CombatUnit: fica fora da grade, de `units` e de
	## `turn_order`, então nunca é alvo e nunca cai.
	var student: StudentData = null

	## A primeira pilha do item com quantidade, ou null.
	func stack_of(item_id: StringName) -> ItemStackData:
		for stack in bag:
			if stack != null and stack.item != null and stack.item.id == item_id and stack.quantity > 0:
				return stack
		return null

	## Quantas do banco ainda podem entrar.
	func reserve_count() -> int:
		if hidden_reserves >= 0:
			return hidden_reserves
		return bench.filter(func(c: CreatureData) -> bool: return c.is_alive() and not creatures_out.has(c)).size()

	## Posição da criatura no time (-1 = fora do roster, como no solo).
	func slot_of(creature: CreatureData) -> int:
		var slot: Variant = roster.find_key(creature)
		return -1 if slot == null else int(slot)

var units: Array[CombatUnit] = []
var turn_order: Array[CombatUnit] = []
var turn_index: int = -1
var round_number: int = 0
var current_unit: CombatUnit
## Quadrados que current_unit já andou neste turno (pode mover em partes).
var movement_used_this_turn: int = 0
## Posição de current_unit no início do turno ("Desfazer Movimentação").
var turn_start_pos: Vector2i = Vector2i.ZERO

var sides: Array[SideState] = [SideState.new(), SideState.new()]

## Atalhos para o lado do jogador do solo (lado 0); o dado é o do SideState.
var player_bonus_actions_remaining: int:
	get: return sides[TEAM_PLAYER].bonus_actions
	set(value): sides[TEAM_PLAYER].bonus_actions = value
var player_bench: Array[CreatureData]:
	get: return sides[TEAM_PLAYER].bench
	set(value): sides[TEAM_PLAYER].bench = value
var player_creatures_used: Dictionary:
	get: return sides[TEAM_PLAYER].creatures_used
	set(value): sides[TEAM_PLAYER].creatures_used = value
var player_fled: bool:
	get: return sides[TEAM_PLAYER].fled
	set(value): sides[TEAM_PLAYER].fled = value
var creatures_out: Dictionary:
	get: return sides[TEAM_PLAYER].creatures_out
	set(value): sides[TEAM_PLAYER].creatures_out = value

## Atalho para o aluno do lado 0 (o do solo); o dado é o do SideState.
var student: StudentData:
	get: return sides[TEAM_PLAYER].student
	set(value): sides[TEAM_PLAYER].student = value
## Ação da rodada do aluno por lado (arquitetura P1): lado -> bool. Só tem a
## chave do lado que tem aluno; renovada no começo de cada rodada.
var student_action_available: Dictionary = {}

var grid_size: Vector2i = Vector2i(8, 6)
## Células que existem na arena (os cantos e buracos cortados não estão aqui).
var valid_cells: Dictionary = {}
## grid_pos -> altura extra (pedra +1; ausente = chão, altura 0).
var terrain_heights: Dictionary = {}
## grid_pos -> "pedra", "arvore" ou "arvore_caida".
var terrain_obstacles: Dictionary = {}
## grid_pos -> {"hp", "max_hp", "fallen"} das árvores.
var trees: Dictionary = {}

## "local" | "host" | "client".
var network_mode: String = "local"

## Luta contra criaturas selvagens (Story 5.4): só nela uma inimiga pode virar
## ajudante. Falso por padrão: aula, debug e o PvP ficam de fora sem precisar
## lembrar de desligar.
var wild_fight: bool = false
## Itens da bolsa nesta luta. A Provação (Story 7.1) desliga: nada de ajuda de
## fora; troca de criatura e skills do aluno seguem valendo.
var items_allowed: bool = true


func side_state(side: int) -> SideState:
	return sides[side]


## Começo de luta: nada do lado fica da anterior.
func reset_sides() -> void:
	sides = [SideState.new(), SideState.new()]


## A luta aceita ajudante: selvagem e no solo.
func allows_helper() -> bool:
	return wild_fight and network_mode == "local"


## A criatura do jogador no solo (lado 0): do time dele e não uma ajudante que
## só está do mesmo lado.
static func is_player_creature(unit: CombatUnit) -> bool:
	return unit.team == TEAM_PLAYER and not unit.is_helper


## Há um ajudante em pé (um de cada vez).
func has_helper() -> bool:
	return units.any(func(u: CombatUnit) -> bool: return u.is_helper and u.is_alive())


func standing_enemies() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for u in units:
		if u.team == TEAM_ENEMY and u.is_alive():
			out.append(u)
	return out


func has_student(side: int = TEAM_PLAYER) -> bool:
	return sides[side].student != null


## Há aluno em algum dos lados (liga as reações).
func any_student() -> bool:
	return has_student(TEAM_PLAYER) or has_student(TEAM_ENEMY)


## O lado ainda tem quem lutar no PvP (Story 8.5, FR13): não fugiu e tem
## criatura em pé ou substituta elegível no banco. O Portal do Fim tira só a
## criatura, então o lado segue com o banco.
func side_can_fight(side: int) -> bool:
	if sides[side].fled:
		return false
	for u in units:
		if u.team == side and u.is_alive() and not u.is_helper:
			return true
	return sides[side].reserve_count() > 0


## Lado vencedor do PvP (0 ou 1), ou -1 com a luta em andamento. Se os dois
## ficam sem ninguém na mesma ação (reflexo), vence quem agiu, como o solo dá a
## vitória antes da derrota. Fugir conta como derrota de quem fugiu.
func winner_side() -> int:
	var first := side_can_fight(TEAM_PLAYER)
	var second := side_can_fight(TEAM_ENEMY)
	if first and second:
		return -1
	if first:
		return TEAM_PLAYER
	if second:
		return TEAM_ENEMY
	return current_unit.team if current_unit != null else TEAM_PLAYER


## A luta já está decidida, pela regra do modo dela.
func is_over() -> bool:
	if network_mode == "local":
		return battle_outcome() != &"ongoing"
	return winner_side() >= 0


## A criatura do lado em campo (no solo, side 0 = a do jogador); nunca a
## ajudante.
func side_unit(side: int) -> CombatUnit:
	for u in units:
		if u.team == side and not u.is_helper:
			return u
	return null


## A ação da rodada do aluno de `side` está livre (false sem aluno).
func student_action_ready(side: int) -> bool:
	return student_action_available.get(side, false)


func height_at(pos: Vector2i) -> int:
	return terrain_heights.get(pos, 0)


## Distância de Chebyshev (8 direções, diagonal custa 1).
static func grid_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Unidade viva na célula (null se vazia).
func unit_at(pos: Vector2i) -> CombatUnit:
	for u in units:
		if u.is_alive() and u.grid_pos == pos:
			return u
	return null


## Atacante colado ao alvo e mais alto: dano ×2.
func has_height_advantage(attacker: CombatUnit, target: CombatUnit) -> bool:
	return grid_distance(attacker.grid_pos, target.grid_pos) == 1 and height_at(attacker.grid_pos) > height_at(target.grid_pos)


## Modificador de acerto por altura entre duas células (±5 se coladas).
func height_to_hit_modifier_for_positions(attacker_pos: Vector2i, target_pos: Vector2i) -> int:
	return CombatRules.height_to_hit_modifier(height_at(attacker_pos), height_at(target_pos), grid_distance(attacker_pos, target_pos) == 1)


func height_to_hit_modifier(attacker: CombatUnit, target: CombatUnit) -> int:
	return height_to_hit_modifier_for_positions(attacker.grid_pos, target.grid_pos)


## Índice da unidade em `units` (é o `actor` dos comandos; -1 se não está).
func index_of(unit: CombatUnit) -> int:
	return units.find(unit)


## Célula onde não dá para pisar: fora da arena, árvore em pé ou caída.
## Pedra é caminhável (é ela que dá altura).
func is_movement_blocked(pos: Vector2i) -> bool:
	if not valid_cells.has(pos):
		return true
	var obstacle: String = terrain_obstacles.get(pos, "")
	return obstacle == "arvore" or obstacle == "arvore_caida"


## Quem um ataque em área do atacante atingiria agora: inimigos vivos
## dentro do raio. A mesma lista serve para a pré-visualização e para resolver.
func area_targets(attacker: CombatUnit, range_squares: int) -> Array[CombatUnit]:
	var targets: Array[CombatUnit] = []
	for u in units:
		if u == attacker or not u.is_alive() or u.team == attacker.team:
			continue
		if grid_distance(attacker.grid_pos, u.grid_pos) <= range_squares:
			targets.append(u)
	return targets


## Resultado da luta agora (FR12), olhando o time todo do jogador:
## &"victory" (nenhum inimigo vivo: caídos ou em fuga); &"ongoing" (alguém do
## jogador em campo, ou uma substituta elegível no banco esperando a troca
## obrigatória); &"fled" (ninguém para lutar, mas alguém saiu vivo: Fugir ou
## Portal do Fim, em campo ou no banco); &"defeat" (todas caídas). Vitória vem
## antes: se a mesma ação derruba os dois lados, o inimigo foi vencido.
func battle_outcome() -> StringName:
	var player_alive := false
	var enemy_alive := false
	for u in units:
		## A ajudante (Story 5.4) não segura a luta nem conta como inimiga.
		if u.is_alive() and not u.is_helper:
			if u.team == TEAM_PLAYER:
				player_alive = true
			else:
				enemy_alive = true
	if not enemy_alive:
		return &"victory"
	if player_alive:
		return &"ongoing"
	if not player_fled and network_mode == "local" and eligible_bench_creature() != null:
		return &"ongoing"
	if player_fled or not creatures_out.is_empty():
		return &"fled"
	for u in units:
		if is_player_creature(u) and u.has_fled:
			return &"fled"
	return &"defeat"


## Pode entrar em campo: viva e não saiu pelo Portal do Fim (FR14).
func is_eligible_substitute(creature: CreatureData, side: int = TEAM_PLAYER) -> bool:
	return creature.is_alive() and not sides[side].creatures_out.has(creature)


## Primeira criatura do banco que pode entrar, ou null.
func eligible_bench_creature(side: int = TEAM_PLAYER) -> CreatureData:
	for creature in sides[side].bench:
		if is_eligible_substitute(creature, side):
			return creature
	return null


## A criatura do jogador em campo (no solo há uma só); nunca a ajudante.
func player_unit() -> CombatUnit:
	return side_unit(TEAM_PLAYER)


## Dentro do retângulo da grade (a célula pode ser buraco: ver valid_cells).
func is_valid_cell(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < grid_size.x and pos.y >= 0 and pos.y < grid_size.y


func is_standing_tree(pos: Vector2i) -> bool:
	return trees.has(pos) and not trees[pos].fallen
