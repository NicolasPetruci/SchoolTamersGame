extends "res://scenes/main/main.gd"
## O litoral e a Vila Allegria (Story 5.1), só no solo. Herda do main.gd a luta,
## o desmaio, a volta à escola, o Caderno e a faixa; troca o chão (tiles e transições),
## o cenário (mapa fixo de data/regions/) e soma os moradores, a ponte e a névoa.
## Não há monstro à vista: andar no mato sorteia um encontro escondido, com as
## espécies do período (Story 5.2). As fumaças seguem no
## main.tscn, com o monstro visível.

const MapData := preload("res://resources/region/region_map_data.gd")
const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const TilesetScript := preload("res://scenes/region/region_tileset.gd")
const NpcScript := preload("res://scenes/region/region_npc.gd")
const HouseScript := preload("res://scenes/region/region_house.gd")
const AreaMapScript := preload("res://systems/exploration/area_map.gd")
const EncounterTableScript := preload("res://systems/exploration/encounter_table.gd")
const NestScript := preload("res://scenes/region/region_nest.gd")
const NestSpawnerScript := preload("res://systems/exploration/nest_spawner.gd")
const EggDropScript := preload("res://systems/exploration/egg_drop.gd")
const ShopUiScript := preload("res://scenes/shop/shop_ui.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const NpcTalkFlowScript := preload("res://scenes/common/npc_talk_flow.gd")
const QuestFlowScript := preload("res://scenes/common/quest_flow.gd")
const CompanionScript := preload("res://scenes/region/escort_companion.gd")

const MAP_PATH := "res://data/regions/region_1/litoral.tres"
## Acima de tudo do mapa (que usa z = y) e abaixo das telas (CanvasLayer).
const FOG_Z := 2000
## Células desenhadas além da borda, repetindo a vizinha: a câmera não vê o vazio.
const BORDER := 10
## Quantas falas cada um tem, ditas em rodízio durante a visita.
const LINE_COUNTS := {&"fisher": 2, &"resident": 3, &"boy": 2, &"bridge": 1}
## Este não é gente: a fala vai sem o nome na frente.
const SIGNS: Array[StringName] = [&"bridge"]

var map: MapData
var ground: TileMapLayer
var fog: TileMapLayer
## A loja da barraca (Story 5.5).
var shop_ui: ShopUiScript
## Célula do aluno na última abertura da névoa.
var _fog_cell := Vector2i(-9999, -9999)
## Próxima fala de cada um (só desta visita, sem estado salvo).
var _next_line := {}
## Última célula pisada: só entrar numa célula diferente conta como passo.
var _step_cell := Vector2i.ZERO
## Células de mato que ainda faltam pisar antes de poder vir um encontro.
var _grace_left := 0
## A luta em andamento é de um encontro escondido (para desmaiar na derrota); a de
## debug não. Marcado antes de a luta começar: o inimigo pode agir primeiro e
## acabar com ela dentro do próprio start_combat.
var _hidden_fight := false
## O aviso de time sem forças aparece uma vez por visita.
var _warned_exhausted := false
## Os NPCs (NpcData) deste mapa e as missões de grau (Story 6.3).
var _talk_flow: NpcTalkFlowScript
## As missões dos moradores e a fila de avisos (Story 6.4).
var _quest_flow: QuestFlowScript
## A primeira tentativa da Provação já foi conferida nesta visita (Story 7.3).
var _trial_called := false
var _arrival_scene_checked := false
## Quem o aluno está escoltando; nulo sem escolta.
var companion: CompanionScript


func _ready() -> void:
	map = load(MAP_PATH)
	grid_size = map.size()
	super._ready()
	## Chegar não é pisar: a folga começa cheia.
	_restart_grace()
	shop_ui = ShopUiScript.new()
	add_child(shop_ui)
	_quest_flow = QuestFlowScript.new()
	add_child(_quest_flow)
	_quest_flow.setup(self)
	_spawn_villagers()
	_spawn_npcs()
	_refresh_escort()
	GameEvents.quest_state_changed.connect(_on_game_events_quest_state_changed)
	_spawn_nests()
	_build_fog()
	GameEvents.area_revealed.connect(_on_game_events_area_revealed)
	GameEvents.day_advanced.connect(_on_game_events_day_advanced)


## Volta a grade ao padrão: a cena seguinte sai da árvore antiga antes de entrar.
func _exit_tree() -> void:
	IsoGrid.bounds_size = IsoGrid.GRID_SIZE
	if GameEvents.area_revealed.is_connected(_on_game_events_area_revealed):
		GameEvents.area_revealed.disconnect(_on_game_events_area_revealed)
	if GameEvents.day_advanced.is_connected(_on_game_events_day_advanced):
		GameEvents.day_advanced.disconnect(_on_game_events_day_advanced)
	if GameEvents.quest_state_changed.is_connected(_on_game_events_quest_state_changed):
		GameEvents.quest_state_changed.disconnect(_on_game_events_quest_state_changed)


## A névoa e o encontro só mudam quando o aluno troca de célula: parado, ou
## andando dentro da mesma, nada acontece.
func _process(_delta: float) -> void:
	var cell := _player_cell()
	if cell != _step_cell:
		_step_cell = cell
		_on_cell_entered(cell)
	_update_fog()
	_show_arrival_scene()
	_call_trial()
	_show_quest_notice()


# --- Ganchos do main.gd ---

func _bounds_size() -> int:
	return grid_size


func _return_point_cell() -> Vector2i:
	return map.return_cell


## O save só acontece na escola: à região só se chega do cais.
func _start_cell() -> Vector2i:
	return map.arrival_cell


## Sem monstro visível nem surgimento (Story 5.2).
func _spawn_initial_wild() -> void:
	pass


func _setup_wild_spawn_timer() -> void:
	pass


## Toda luta (a de debug também) recomeça a folga; só o encontro escondido
## desmaia na derrota, que o main.gd não trata sem monstro no mapa.
func _on_combat_finished(victory: bool, combat: CanvasLayer, wild_monster: CharacterBody2D) -> void:
	var hidden := _hidden_fight
	var outcome: int = combat.outcome
	## Tirados do combate antes de tudo: cada drop vira ovo uma vez só.
	var drops: Array[StringName] = combat.egg_drops
	combat.egg_drops = [] as Array[StringName]
	var defeated: Array[StringName] = []
	if hidden and outcome == CombatScript.Outcome.VITORIA:
		defeated = _defeated_species(combat)
	super._on_combat_finished(victory, combat, wild_monster)
	_hidden_fight = false
	_restart_grace()
	if hidden and outcome == CombatScript.Outcome.DERROTA:
		_faint()
	elif hidden and outcome == CombatScript.Outcome.VITORIA:
		Quests.report_defeated(map.id, defeated)
		var eggs := EggDropScript.grant(GameState.player, drops)
		if not eggs.is_empty():
			var key := "REGION.EGG_DROP_ONE" if eggs.size() == 1 else "REGION.EGG_DROP_MANY"
			_show_notice(tr(key).format({"n": eggs.size()}))


## As espécies dos selvagens que caíram na luta (Story 6.4).
func _defeated_species(combat: CanvasLayer) -> Array[StringName]:
	var found: Array[StringName] = []
	for unit: CombatUnit in combat.units:
		if unit.team == CombatScript.TEAM_ENEMY and not unit.creature.is_alive():
			found.append(unit.creature.species_id)
	return found


## Desmaiar ou voltar para a escola encerra a escolta, antes de o tempo passar.
func _faint() -> void:
	if not _traveling:
		Quests.report_left(map.id)
	super._faint()


func _on_return_dialog_chosen(index: int) -> void:
	if index == 0 and not _traveling and not in_combat:
		Quests.report_left(map.id)
	super._on_return_dialog_chosen(index)


## Com alguém sendo escoltado, voltar avisa o que se perde, com o "Não" no foco.
func _on_return_point_open_requested() -> void:
	var escort := Quests.escort_of(map.id)
	if escort == null:
		super._on_return_point_open_requested()
	elif _can_open_return_point():
		var text := "%s\n\n%s" % [tr("TRAVEL.RETURN_PROMPT"),
				tr("QUEST.LEAVE_ESCORT").format({"name": tr(escort.companion_name_key), "n": escort.indemnity})]
		_open_choice(text, [tr("COMMON.NO"), tr("COMMON.YES")], _on_escort_return_chosen)


func _on_escort_return_chosen(index: int) -> void:
	if index == 1:
		_on_return_dialog_chosen(0)


# --- História (Story 10.2) ---

## A primeira vez na vila, depois de viajar hoje, com o mapa livre. Quem já tinha
## saído antes da cena existir é marcado na saída (ExplorationService.leave).
func _show_arrival_scene() -> void:
	if _arrival_scene_checked or not _can_start_encounter() or not _can_open_return_point():
		return
	_arrival_scene_checked = true
	var data := GameState.player
	if data == null or data.calendar == null or data.calendar.last_exploration_day != data.calendar.day \
			or data.calendar.fired_beats.has(StoryRules.VILLAGE_ARRIVAL):
		return
	var scene := CutscenePlayer.start(self, StoryRules.VILLAGE_ARRIVAL, {"student": data.student, "period": data.calendar.period})
	if scene != null:
		scene.finished.connect(func(_skipped: bool) -> void:
			StoryDirector.mark_scene_seen(data, StoryRules.VILLAGE_ARRIVAL)
			_restart_grace())


# --- Provação (Story 7.3) ---

## Uma vez por visita, com o mapa livre (depois da transição e do banner).
func _call_trial() -> void:
	if _trial_called or _talk_flow == null or not _can_start_encounter() or not _can_open_return_point():
		return
	_trial_called = true
	_talk_flow.call_first_trial()


# --- Missões (Story 6.4) ---

## Um aviso da fila por vez, só com o mapa livre.
func _show_quest_notice() -> void:
	if _quest_flow == null or Quests.next_notice() == null or not _can_open_return_point():
		return
	if (_overworld_ui != null and _overworld_ui.has_banner()) or not OverworldUiScript.bag_toggle_allowed(get_tree()):
		return
	_quest_flow.show_next_notice()


## O acompanhante existe enquanto a escolta está ativa: sai de perto de quem pediu.
func _refresh_escort() -> void:
	var quest := Quests.escort_of(map.id)
	if companion != null and (quest == null or companion.quest != quest):
		remove_child(companion)
		companion.queue_free()
		companion = null
	if quest == null or companion != null:
		return
	var cell: Vector2i = map.places.get(quest.giver_id, _player_cell())
	companion = CompanionScript.new()
	companion.setup(quest, player, IsoGrid.to_world(cell.x, cell.y) + Vector2(36, 8))
	add_child(companion)


func _on_game_events_quest_state_changed(_quest_id: StringName, _state: int) -> void:
	_refresh_escort()


## A loja aberta segura o ponto de volta, os moradores e os ninhos, também pelo
## clique. O resto (andar, encontro, Caderno, bolsa) já olha o grupo que ela entra.
func _can_open_return_point() -> bool:
	if _talk_flow != null and _talk_flow.is_busy():
		return false
	if _quest_flow != null and _quest_flow.is_busy():
		return false
	return not _shop_open() and super._can_open_return_point()


## Nem a luta de debug abre por baixo da loja ou do questionário.
func _start_debug_combat() -> void:
	if not _shop_open() and not (_quest_flow != null and _quest_flow.is_busy()):
		super._start_debug_combat()


## Nenhuma tela fica por cima de uma luta.
func _enter_combat() -> void:
	if _shop_open():
		shop_ui.close()
	super._enter_combat()


func _shop_open() -> bool:
	return shop_ui != null and shop_ui.is_open()


## O sexo é sorteado depois do grupo montado, para o sorteio do encontro não
## mudar (Story 5.3).
func _prepare_enemy_team(enemy_team: Array[CreatureData]) -> void:
	EggDropScript.assign_sexes(enemy_team, Dice.world)


func _build_ground() -> void:
	var cells := _drawn_cells()
	ground = IsoMap.new_layer(self, "Ground", -100, TilesetScript.build())
	for cell in cells:
		var kind := _ground_kind(cell)
		ground.set_cell(cell, TilesetScript.ground_row(kind), Vector2i(IsoMap.variant_for(cell), 0))
	_build_transitions(cells)


## Bordas entre os chãos: espuma na beira do mar, a borda do cânion, o meio-fio
## da praça e a grama avançando sobre areia, caminho e praça. Só desenho.
func _build_transitions(cells: Array[Vector2i]) -> void:
	var grass := [MapData.GRASS, MapData.BUSH]
	IsoMap.build_fringe(self, "Foam", -99, "litoral_espuma", cells,
			func(cell: Vector2i) -> bool: return _floor_kind(cell) == MapData.SEA,
			func(cell: Vector2i) -> bool: return not [MapData.SEA, MapData.PIER].has(_floor_kind(cell)))
	IsoMap.build_fringe(self, "CanyonRim", -99, "litoral_borda_canion", cells,
			func(cell: Vector2i) -> bool: return _floor_kind(cell) == MapData.CANYON,
			func(cell: Vector2i) -> bool: return not [MapData.CANYON, MapData.BRIDGE].has(_floor_kind(cell)))
	IsoMap.build_fringe(self, "Curb", -98, "vila_borda", cells,
			func(cell: Vector2i) -> bool: return [MapData.SAND, MapData.PATH].has(_floor_kind(cell)),
			func(cell: Vector2i) -> bool: return _floor_kind(cell) == MapData.PLAZA)
	IsoMap.build_fringe(self, "GrassEdge", -97, "litoral_borda_grama", cells,
			func(cell: Vector2i) -> bool: return [MapData.SAND, MapData.PATH, MapData.PLAZA].has(_floor_kind(cell)),
			func(cell: Vector2i) -> bool: return grass.has(_floor_kind(cell)))
	## Mato alto (onde há encontro): touceiras abaixo do avatar.
	var tuft_set := IsoMap.new_tile_set()
	IsoMap.add_source(tuft_set, 0, "litoral_mato_alto", Vector2i(32, 32), Vector2i(0, 8))
	var tufts := IsoMap.new_layer(self, "Tufts", -96, tuft_set)
	for cell in cells:
		if _floor_kind(cell) == MapData.BUSH:
			tufts.set_cell(cell, 0, Vector2i(IsoMap.variant_for(cell), 0))


## O chão que de fato aparece em `cell` (o que há sob casa, pedra e árvore).
func _floor_kind(cell: Vector2i) -> String:
	var kind := _ground_kind(cell)
	return TilesetScript.GROUND_UNDER.get(kind, kind)


## O chão desenhado em `cell`. Fora do mapa só se repetem mar, areia, cânion e
## grama (o resto viraria listras); pedra e árvore na praia ficam sobre areia.
func _ground_kind(cell: Vector2i) -> String:
	var inside := cell.clamp(Vector2i.ZERO, Vector2i.ONE * (grid_size - 1))
	var kind := map.tile_at(inside)
	if inside != cell and not [MapData.SEA, MapData.SAND, MapData.CANYON].has(kind):
		return MapData.CANYON if kind == MapData.BRIDGE else MapData.GRASS
	if (kind == MapData.ROCK or kind == MapData.TREE) \
			and (map.tile_at(inside + Vector2i.LEFT) == MapData.SAND or map.tile_at(inside + Vector2i.RIGHT) == MapData.SAND):
		return MapData.SAND
	return kind


## A arena repete o chão em que o aluno está (Story 9.3).
func _arena_place() -> StringName:
	match map.tile_at(_player_cell()):
		MapData.SAND, MapData.PIER:
			return &"praia"
		MapData.PLAZA:
			return &"vila"
	return &"campo"


## Casas, pedras e árvores do mapa: nada de sorteio.
func _spawn_scenery() -> void:
	var taken := {}
	var houses := 0
	for cell in map.cells_of(MapData.HOUSE):
		if taken.has(cell):
			continue
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			taken[cell + offset] = true
		var house := HouseScript.new()
		house.variant = houses
		house.position = IsoGrid.to_world(cell.x + 0.5, cell.y + 0.5)
		house.z_index = int(house.position.y)
		add_child(house)
		houses += 1
	for cell in map.cells_of(MapData.ROCK):
		_place_scenery_prop(SceneryProp.Kind.PEDRA, cell)
	for cell in map.cells_of(MapData.TREE):
		_place_scenery_prop(SceneryProp.Kind.ARVORE, cell)


# --- Encontros ---

func _player_cell() -> Vector2i:
	return Vector2i(IsoGrid.to_grid(player.position).round())


## A célula onde o aluno está conta como já pisada.
func _restart_grace() -> void:
	_grace_left = BalanceConfig.current().encounter_grace_cells
	_step_cell = _player_cell()


## Um passo no mato: gasta a folga e, sem ela, sorteia o encontro.
func _on_cell_entered(cell: Vector2i) -> void:
	## Lugar achado e escolta entregue (Story 6.4).
	Quests.report_cell(map.id, cell)
	if map.tile_at(cell) != MapData.BUSH:
		return
	if _grace_left > 0:
		_grace_left -= 1
		return
	if not _can_start_encounter():
		return
	## O período é o do calendário do jogador: explorando o tempo não passa.
	var period := GameState.player.calendar.period
	var species_id := EncounterTableScript.roll(map.ecosystem, period, Dice.world)
	if species_id == &"":
		return
	if not _has_living_tamed_creature():
		if not _warned_exhausted:
			_warned_exhausted = true
			_show_notice(tr("REGION.TEAM_EXHAUSTED"))
		return
	_hidden_fight = true
	_start_solo_combat(species_id, map.ecosystem.species_for(period))


## Fechada (Story 5.7): a cena aberta por outro caminho, ou o dia virado com o
## aluno aqui, não tem encontro, ninho nem barraca.
func _region_open() -> bool:
	var data := GameState.player
	return data != null and data.calendar != null and RegionScheduleScript.is_open(map, data.calendar.day)


## Nada de luta em combate ou viagem, com o Caderno, a bolsa, uma conversa ou
## outra tela aberta, nem com o banner da semana na tela.
func _can_start_encounter() -> bool:
	if in_combat or _traveling or not _region_open():
		return false
	if notebook_ui != null and notebook_ui.is_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	if _overworld_ui != null and _overworld_ui.has_banner():
		return false
	return OverworldUiScript.bag_toggle_allowed(get_tree())


# --- Vila ---

func _spawn_villagers() -> void:
	for id: StringName in map.places:
		if not NpcScript.NAME_KEYS.has(id):
			continue
		var npc: StaticBody2D = NpcScript.new()
		npc.place_id = id
		var cell: Vector2i = map.places[id]
		npc.position = IsoGrid.to_world(cell.x, cell.y)
		npc.z_index = int(npc.position.y)
		npc.can_open = _can_open_return_point
		npc.open_requested.connect(_on_villager_open_requested.bind(id))
		add_child(npc)


## Os NPCs do mapa daqui, pelo mesmo fluxo do hub (Story 6.3).
func _spawn_npcs() -> void:
	_talk_flow = NpcTalkFlowScript.new()
	_talk_flow.enter_combat = _enter_combat
	_talk_flow.exit_combat = _exit_npc_combat
	add_child(_talk_flow)
	_talk_flow.setup(self, map.id, _can_open_return_point)
	_talk_flow.refresh()


## A volta de uma luta com NPC: o mapa como estava, sem desmaio nem drop.
func _exit_npc_combat() -> void:
	lit_ambient.resume()
	player.set_physics_process(true)
	in_combat = false
	if _overworld_ui != null:
		_overworld_ui.exit_combat()
	_restart_grace()


func _on_villager_open_requested(id: StringName) -> void:
	if not _can_open_return_point():
		return
	## A barraca não fala: abre a loja da região (Story 5.5).
	if id == &"stall":
		if not _region_open():
			_open_choice(tr("REGION.STALL_CLOSED"), [tr("COMMON.OK")])
			return
		if not _quest_flow.talk(id, Callable(), tr("QUEST.BUTTON.SHOP"), _open_shop):
			_open_shop()
		return
	## Com assunto de missão (Story 6.4) as frases de sempre ficam para depois.
	if _quest_flow.talk(id):
		return
	var index: int = _next_line.get(id, 0)
	_next_line[id] = (index + 1) % int(LINE_COUNTS[id])
	var text := tr("REGION.SAY.%s_%d" % [String(id).to_upper(), index + 1])
	if not SIGNS.has(id):
		text = "%s\n\n%s" % [tr(NpcScript.NAME_KEYS[id]), text]
	_open_choice(text, [tr("COMMON.OK")])


func _open_shop() -> void:
	shop_ui.open_for(GameState.player, map.shop)


# --- Ninhos ---

func _spawn_nests() -> void:
	if not _region_open():
		return
	for id: StringName in map.nests:
		var nest: StaticBody2D = NestScript.new()
		nest.place_id = id
		var cell: Vector2i = map.nests[id]
		nest.position = IsoGrid.to_world(cell.x, cell.y)
		nest.z_index = int(nest.position.y)
		nest.full = NestSpawnerScript.is_full(GameState.player, id)
		nest.can_open = _can_open_return_point
		nest.open_requested.connect(_on_nest_open_requested.bind(nest))
		add_child(nest)


func _on_nest_open_requested(nest: NestScript) -> void:
	if not _can_open_return_point() or not _region_open():
		return
	var id: StringName = nest.place_id
	var data := GameState.player
	var text := ""
	if NestSpawnerScript.is_full(data, id):
		var egg := NestSpawnerScript.take(data, id, map.ecosystem, Dice.world)
		if egg == null:
			return
		text = tr("REGION.NEST.EGG").format({"species": ContentDB.species(egg.species_id).species})
		Quests.report_nest(map.id)
	else:
		var days := NestSpawnerScript.days_left(data, id)
		text = tr("REGION.NEST.EMPTY_ONE" if days == 1 else "REGION.NEST.EMPTY_MANY").format({"n": days})
	nest.set_full(NestSpawnerScript.is_full(data, id))
	_open_choice(text, [tr("COMMON.OK")])


## A tecla de debug passa o tempo com o aluno aqui: os ninhos se redesenham e, se
## a região fechou nesta virada, saem junto com a loja.
func _on_game_events_day_advanced(_day: int) -> void:
	var open := _region_open()
	if not open and _shop_open():
		shop_ui.close()
	for child in get_children():
		if child is NestScript:
			if not open:
				remove_child(child)
				child.queue_free()
				continue
			child.set_full(NestSpawnerScript.is_full(GameState.player, child.place_id))


# --- Névoa ---

## Célula da névoa sobre `cell` (cheia ou a borda).
func is_fogged(cell: Vector2i) -> bool:
	return fog.get_cell_source_id(cell) != -1


func _build_fog() -> void:
	fog = IsoMap.new_layer(self, "Fog", FOG_Z, TilesetScript.build_fog())
	## A névoa não é do mundo: nem colide nem recebe a luz.
	fog.collision_enabled = false
	fog.material = null
	## Sem o Lit, a névoa escurece pelo tom do ambiente.
	lit_ambient.add_tinted(fog)
	if AreaMapScript.is_revealed(GameState.player, map.reveal_area):
		return
	for cell in _drawn_cells():
		fog.set_cell(cell, TilesetScript.SOURCE_ID, TilesetScript.FOG_FULL)
	_update_fog()


## Abre em volta do aluno; o que já abriu fica aberto até sair da região.
func _update_fog() -> void:
	if player == null or fog == null:
		return
	var center := Vector2i(IsoGrid.to_grid(player.position).round())
	if center == _fog_cell:
		return
	_fog_cell = center
	var radius := BalanceConfig.current().fog_reveal_radius
	for dy in range(-radius - 1, radius + 2):
		for dx in range(-radius - 1, radius + 2):
			var cell := center + Vector2i(dx, dy)
			var distance := Vector2(dx, dy).length()
			if distance <= radius:
				fog.erase_cell(cell)
			elif distance <= radius + 1 and fog.get_cell_atlas_coords(cell) == TilesetScript.FOG_FULL:
				fog.set_cell(cell, TilesetScript.SOURCE_ID, TilesetScript.FOG_EDGE)


## O mapa usado aqui mesmo (Bolsa do Caderno) tira a névoa na hora.
func _on_game_events_area_revealed(area_id: StringName) -> void:
	if area_id != map.reveal_area:
		return
	fog.clear()


func _drawn_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in range(-BORDER, grid_size + BORDER):
		for col in range(-BORDER, grid_size + BORDER):
			cells.append(Vector2i(col, row))
	return cells
