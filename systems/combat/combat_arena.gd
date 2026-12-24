class_name CombatArena
extends RefCounted
## Arena procedural, terreno e visão do combate (Story 1.7, FR1/FR9).
##
## Só regra sobre o CombatState: sem nó e sem log. Os números vêm do
## BalanceConfig e o acaso só do Dice — na MESMA ordem do protótipo, para o
## mesmo seed gerar a mesma arena e a mesma luta.

## Escuridão: até vision_range (tocha, 4) a célula é vista limpa; depois vêm
## duas faixas de penumbra e, além delas, a célula fica quase escondida.
const VISION_DIM_BAND := 2
const VISION_DARK_BAND := 1
const VISION_FACTOR_DIM := 0.68
const VISION_FACTOR_DARK := 0.42
const VISION_FACTOR_HIDDEN := 0.22

const DIRS_4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


# --- Forma da arena ---

## Arena de tamanho sorteado com os 4 cantos cortados em profundidades
## independentes e buracos no meio (sem nunca desconectar a arena).
static func generate_shape(state: CombatState) -> void:
	var balance := BalanceConfig.current()
	state.grid_size = Vector2i(Dice.range_i(balance.arena_min_width, balance.arena_max_width), Dice.range_i(balance.arena_min_height, balance.arena_max_height))
	state.valid_cells.clear()

	var cut_tl := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_tr := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_bl := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_br := Dice.range_i(0, balance.arena_max_corner_cut)

	for y in state.grid_size.y:
		for x in state.grid_size.x:
			if is_corner_cut(state.grid_size, x, y, cut_tl, cut_tr, cut_bl, cut_br):
				continue
			state.valid_cells[Vector2i(x, y)] = true

	carve_holes(state)


static func is_corner_cut(grid_size: Vector2i, x: int, y: int, cut_tl: int, cut_tr: int, cut_bl: int, cut_br: int) -> bool:
	if cut_tl > 0 and x + y < cut_tl:
		return true
	if cut_tr > 0 and (grid_size.x - 1 - x) + y < cut_tr:
		return true
	if cut_bl > 0 and x + (grid_size.y - 1 - y) < cut_bl:
		return true
	if cut_br > 0 and (grid_size.x - 1 - x) + (grid_size.y - 1 - y) < cut_br:
		return true
	return false


## Tenta tirar arena_hole_ratio das células (buracos); cada remoção só vale
## se a arena continuar conectada, senão a célula volta.
static func carve_holes(state: CombatState) -> void:
	var target := int(state.valid_cells.size() * BalanceConfig.current().arena_hole_ratio)
	if target <= 0:
		return
	var candidates: Array = state.valid_cells.keys()
	## Dice.shuffle e não Array.shuffle(): o shuffle do Array usa o RNG global
	## e os buracos mudariam com o mesmo seed.
	Dice.shuffle(candidates)
	var carved := 0
	for pos in candidates:
		if carved >= target:
			break
		state.valid_cells.erase(pos)
		if is_arena_connected(state.valid_cells):
			carved += 1
		else:
			state.valid_cells[pos] = true


## Flood-fill em 4 direções: true se toda célula da arena alcança as outras.
static func is_arena_connected(valid_cells: Dictionary) -> bool:
	if valid_cells.is_empty():
		return true
	var start: Vector2i = valid_cells.keys()[0]
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_back()
		for d in DIRS_4:
			var n: Vector2i = cur + d
			if valid_cells.has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen.size() == valid_cells.size()


## Até `count` células da arena a partir da coluna, de cima para baixo; se a
## coluna não tiver células o bastante, segue para as colunas rumo ao centro.
static func spawn_positions(state: CombatState, column: int, count: int) -> Array[Vector2i]:
	var direction := 1 if column == 0 else -1
	var positions: Array[Vector2i] = []
	var search_column := column
	var columns_tried := 0

	while positions.size() < count and columns_tried < state.grid_size.x:
		for row in state.grid_size.y:
			var pos := Vector2i(search_column, row)
			if state.valid_cells.has(pos) and not positions.has(pos):
				positions.append(pos)
				if positions.size() >= count:
					break
		search_column += direction
		columns_tried += 1

	while positions.size() < count:
		positions.append(positions[-1] if not positions.is_empty() else Vector2i(column, 0))
	return positions


# --- Terreno ---

## Pedras (altura, pisáveis) e árvores (bloqueiam, com HP) espalhadas pela
## arena, longe das células de spawn.
static func generate_terrain(state: CombatState, excluded_positions: Array) -> void:
	var excluded := {}
	for pos in excluded_positions:
		excluded[pos] = true

	var balance := BalanceConfig.current()
	var obstacle_count := Dice.range_i(balance.min_obstacles, balance.max_obstacles)
	var attempts := 0
	var placed := 0
	while placed < obstacle_count and attempts < obstacle_count * 20:
		attempts += 1
		var pos := Vector2i(Dice.range_i(0, state.grid_size.x - 1), Dice.range_i(0, state.grid_size.y - 1))
		if not state.valid_cells.has(pos) or excluded.has(pos) or state.terrain_obstacles.has(pos):
			continue

		if Dice.chance(0.5):
			state.terrain_obstacles[pos] = "pedra"
			state.terrain_heights[pos] = balance.rock_height
		else:
			state.terrain_obstacles[pos] = "arvore"
			var hp := Dice.range_i(balance.tree_min_hp, balance.tree_max_hp)
			state.trees[pos] = {"hp": hp, "max_hp": hp, "fallen": false}

		placed += 1


## Arena do PvP (Story 8.3): forma e terreno tirados de uma seed própria, a
## única que vai ao cliente, para os dois lados montarem a mesma arena. O RNG
## da luta volta ao ponto em que estava: a seed dos dados fica só no host.
static func generate_seeded(state: CombatState, arena_seed: int) -> void:
	var saved := Dice.save_state()
	Dice.set_seed(arena_seed)
	state.terrain_heights.clear()
	state.terrain_obstacles.clear()
	state.trees.clear()
	generate_shape(state)
	var spawns := spawn_positions(state, 0, 1) + spawn_positions(state, state.grid_size.x - 1, 1)
	generate_terrain(state, spawns)
	Dice.restore_state(saved)


## A árvore cai no sentido oposto a quem deu o golpe final.
static func fall_direction(attacker_pos: Vector2i, tree_pos: Vector2i) -> Vector2i:
	return Vector2i(clampi(tree_pos.x - attacker_pos.x, -1, 1), clampi(tree_pos.y - attacker_pos.y, -1, 1))


## Nome da direção para o log (texto sem acento até a Story 4.11).
static func direction_name(dir: Vector2i) -> String:
	if dir.y == 0:
		return "leste" if dir.x > 0 else "oeste"
	if dir.x == 0:
		return "sul" if dir.y > 0 else "norte"
	if dir.x > 0:
		return "sudeste" if dir.y > 0 else "nordeste"
	return "sudoeste" if dir.y > 0 else "noroeste"


# --- Escuridão ---

## Fator de visão da célula (1.0 = limpa): o melhor entre as unidades vivas
## de `side` (no PvP cada lado vê pela própria tocha), pela distância.
static func vision_factor(state: CombatState, pos: Vector2i, side: int = CombatState.TEAM_PLAYER) -> float:
	var best := VISION_FACTOR_HIDDEN
	for u in state.units:
		## A ajudante não leva a tocha do aluno: não revela a arena.
		if u.team != side or u.is_helper or not u.is_alive():
			continue
		var dist := CombatState.grid_distance(u.grid_pos, pos)
		var factor := 1.0
		if dist > u.vision_range + VISION_DIM_BAND + VISION_DARK_BAND:
			factor = VISION_FACTOR_HIDDEN
		elif dist > u.vision_range + VISION_DIM_BAND:
			factor = VISION_FACTOR_DARK
		elif dist > u.vision_range:
			factor = VISION_FACTOR_DIM
		best = maxf(best, factor)
	return best
