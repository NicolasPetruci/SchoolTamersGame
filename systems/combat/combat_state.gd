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

var units: Array[CombatUnit] = []
var turn_order: Array[CombatUnit] = []
var turn_index: int = -1
var round_number: int = 0
var current_unit: CombatUnit
## Quadrados que current_unit já andou neste turno (pode mover em partes).
var movement_used_this_turn: int = 0
## Posição de current_unit no início do turno ("Desfazer Movimentação").
var turn_start_pos: Vector2i = Vector2i.ZERO
## Ações bônus da bolsa nesta luta (BalanceConfig.bonus_actions_per_combat).
var player_bonus_actions_remaining: int = BalanceConfig.current().bonus_actions_per_combat

## Criaturas do jogador fora de campo (só solo): a troca pela bolsa põe a
## ativa aqui e tira uma daqui.
var player_bench: Array[CreatureData] = []
## Toda criatura do jogador que esteve em campo nesta luta (divide o XP).
## Chave = CreatureData, valor true.
var player_creatures_used: Dictionary = {}
## O jogador fugiu (Fugir): a luta acaba como fuga, sem troca obrigatória.
var player_fled: bool = false
## Criaturas do jogador que saíram pelo Portal do Fim (FR14): ficam fora até o
## fim da luta, mesmo com vida. Chave = CreatureData, valor true.
var creatures_out: Dictionary = {}

## Aluno do jogador nesta luta (Story 2.3, FR16); null sem aluno (save antigo,
## fumaças, coop). De propósito NÃO é CombatUnit: fica fora da grade, de
## `units` e de `turn_order`, então nunca é alvo e nunca cai.
var student: StudentData = null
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
## ajudante. Falso por padrão: aula, debug, coop e lutas futuras contra gente
## ficam de fora sem precisar lembrar de desligar.
var wild_fight: bool = false
## Itens da bolsa nesta luta. A Provação (Story 7.1) desliga: nada de ajuda de
## fora; troca de criatura e skills do aluno seguem valendo.
var items_allowed: bool = true


## A luta aceita ajudante: selvagem e no solo.
func allows_helper() -> bool:
	return wild_fight and network_mode == "local"


## A criatura do jogador (no coop, de qualquer jogador): do time dele e não uma
## ajudante que só está do mesmo lado.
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


func has_student() -> bool:
	return student != null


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
func is_eligible_substitute(creature: CreatureData) -> bool:
	return creature.is_alive() and not creatures_out.has(creature)


## Primeira criatura do banco que pode entrar, ou null.
func eligible_bench_creature() -> CreatureData:
	for creature in player_bench:
		if is_eligible_substitute(creature):
			return creature
	return null


## A criatura do jogador em campo (no solo há uma só); nunca a ajudante.
func player_unit() -> CombatUnit:
	for u in units:
		if is_player_creature(u):
			return u
	return null


## Dentro do retângulo da grade (a célula pode ser buraco: ver valid_cells).
func is_valid_cell(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < grid_size.x and pos.y >= 0 and pos.y < grid_size.y


func is_standing_tree(pos: Vector2i) -> bool:
	return trees.has(pos) and not trees[pos].fallen
