extends Node2D

@export var grid_size: int = 12
@export var tile_width: float = 64.0
@export var tile_height: float = 32.0

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var bag_ui_scene: PackedScene = preload("res://scenes/bag_ui/bag_ui.tscn")
var combat_scene: PackedScene = preload("res://scenes/combat/combat.tscn")
var wild_monster_scene: PackedScene = preload("res://scenes/wild_monster/wild_monster.tscn")

## Criaturas de exemplo usadas so pelo combate de debug (tecla C) e pela
## luta coop multiplayer (ver _on_wild_monster_bumped — mesma simplificacao
## de criaturas fixas do "Duelo Rapido" em multiplayer_menu.gd).
var demo_creature_slime: CreatureData = preload("res://resources/creature/exemplo_slime.tres")
var demo_creature_lobo: CreatureData = preload("res://resources/creature/exemplo_lobo_sombrio.tres")

## Pool de criaturas que podem aparecer como monstro selvagem no mapa — usado
## tanto no spawn inicial quanto pelo gerador periodico. WILD_CREATURE_PATHS
## e' a MESMA lista em forma de caminho (mesmo indice) — usada pra' avisar o
## outro peer "spawna essa especie" sem transmitir o Resource inteiro por RPC.
var wild_creature_pool: Array[CreatureData] = [
	preload("res://resources/creature/exemplo_slime.tres"),
	preload("res://resources/creature/exemplo_lobo_sombrio.tres"),
	preload("res://resources/creature/exemplo_fera_vermelha.tres"),
]
const WILD_CREATURE_PATHS := [
	"res://resources/creature/exemplo_slime.tres",
	"res://resources/creature/exemplo_lobo_sombrio.tres",
	"res://resources/creature/exemplo_fera_vermelha.tres",
]

const SCENERY_MIN_PROPS := 10
const SCENERY_MAX_PROPS := 18

## A cada quanto tempo (segundos), fora de combate, o gerador tenta spawnar
## uma criatura selvagem nova no mapa.
const WILD_SPAWN_INTERVAL_SECONDS := 60.0
## Teto de criaturas selvagens simultaneas — evita acumular infinito se o
## jogador ficar evitando combate.
const MAX_WILD_MONSTERS := 6
## Distancia minima (em pixels) do jogador pra uma criatura nova poder nascer ali.
const MIN_SPAWN_DISTANCE_FROM_PLAYER := 96.0

var bag_ui: CanvasLayer
## Sempre o avatar CONTROLADO LOCALMENTE (solo: o unico; multiplayer: o
## deste peer especificamente — ver _setup_multiplayer_players()).
var player: CharacterBody2D
var wild_monsters: Array[CharacterBody2D] = []
var in_combat: bool = false
var wild_spawn_timer: Timer
var _wild_monster_next_id: int = 0

## --- Multiplayer (Fase 1, MVP) ---
## Se ha' uma sessao de rede ativa quando o overworld carrega (chegou aqui
## via multiplayer_menu.gd), spawna um avatar por peer conectado, e so' o
## HOST gera/controla o resto do mundo (monstro selvagem, cenario, gerador
## periodico) — o cliente so' recebe copias por RPC. Ver resumo da
## implementacao pras simplificacoes (sem terreno de combate na luta coop,
## criaturas fixas em vez do time domado de cada jogador, etc).
func _is_multiplayer_active() -> bool:
	return multiplayer.multiplayer_peer != null

func _ready() -> void:
	_build_ground()

	if _is_multiplayer_active():
		_setup_multiplayer_players()
	else:
		_place_player()

	_setup_bag_ui()

	if not _is_multiplayer_active() or multiplayer.is_server():
		_spawn_wild_monster(wild_creature_pool[2].duplicate(true), _grid_to_iso(2, grid_size - 2), WILD_CREATURE_PATHS[2])
		_spawn_scenery()
		_setup_wild_spawn_timer()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_bag"):
		bag_ui.toggle()
	if event.is_action_pressed("debug_combat") and not _is_multiplayer_active():
		_start_debug_combat()

func _setup_bag_ui() -> void:
	bag_ui = bag_ui_scene.instantiate()
	add_child(bag_ui)

func _start_debug_combat() -> void:
	_enter_combat()

	var combat := combat_scene.instantiate()
	add_child(combat)
	combat.finished.connect(_on_combat_finished.bind(combat, null))

	var player_team: Array[CreatureData] = [demo_creature_slime.duplicate(true)]
	var enemy_team: Array[CreatureData] = [demo_creature_lobo.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

## Cria um avatar POR PEER ja conectado (host = sempre peer 1, mais quem
## estiver em multiplayer.get_peers()). Cada avatar so' e' controlado
## localmente por quem for o dono (ver player.gd:_is_locally_controlled()).
## Nome deterministico ("Player<id>") pra' bater com o mesmo NodePath dos
## dois lados — o RPC do Godot roteia por NodePath, entao isso e' essencial
## pra' rpc_receive_position() chegar no avatar certo.
## IMPORTANTE: do lado do CLIENTE, multiplayer.get_peers() TAMBEM inclui o
## host (peer 1) — sem o "not peer_ids.has(id)" abaixo isso duplicava "Player1"
## e quebrava o NodePath matching (o segundo avatar levava um nome diferente
## do Godot pra evitar colisao, e o RPC de posicao parava de achar o no certo).
func _setup_multiplayer_players() -> void:
	var peer_ids: Array[int] = [1]
	for id in multiplayer.get_peers():
		if not peer_ids.has(id):
			peer_ids.append(id)

	var center := grid_size / 2
	for i in peer_ids.size():
		var id: int = peer_ids[i]
		var avatar := player_scene.instantiate()
		avatar.name = "Player%d" % id
		avatar.peer_id = id
		avatar.position = _grid_to_iso(center + i, center)
		add_child(avatar)
		if id == multiplayer.get_unique_id():
			player = avatar

func _spawn_wild_monster(creature_data: CreatureData, spawn_position: Vector2, creature_path: String) -> CharacterBody2D:
	var monster := wild_monster_scene.instantiate()
	monster.name = "WildMonster%d" % _wild_monster_next_id
	monster.creature = creature_data
	monster.position = spawn_position
	monster.player_bumped.connect(_on_wild_monster_bumped.bind(monster))
	wild_monsters.append(monster)
	add_child(monster)

	if _is_multiplayer_active():
		rpc_spawn_wild_monster.rpc(_wild_monster_next_id, creature_path, spawn_position)

	_wild_monster_next_id += 1
	return monster

## So' o CLIENTE recebe isso. Cria uma copia NAO-autoritativa (wild_monster.gd
## ja se desliga de simular fisica/IA quando nao e' o host) so' pra existir
## visualmente e receber a posicao via wild_monster.gd:rpc_receive_position.
@rpc("authority", "call_remote", "reliable")
func rpc_spawn_wild_monster(id: int, creature_path: String, spawn_position: Vector2) -> void:
	var monster := wild_monster_scene.instantiate()
	monster.name = "WildMonster%d" % id
	monster.creature = (load(creature_path) as CreatureData).duplicate(true)
	monster.position = spawn_position
	add_child(monster)

## So' o HOST chama isso (bump so' e' detectado no lado autoritativo do
## monstro). Em multiplayer monta uma luta COOP (as 2 criaturas fixas dos
## jogadores contra o monstro, que fica sem dono = IA — ver combat.gd) e
## avisa o cliente via RPC pra montar a mesma luta do lado dele.
func _on_wild_monster_bumped(monster: CharacterBody2D) -> void:
	_enter_combat()

	var combat := combat_scene.instantiate()
	combat.name = "Combat"
	add_child(combat)
	combat.finished.connect(_on_combat_finished.bind(combat, monster))

	if _is_multiplayer_active():
		var host_id := multiplayer.get_unique_id()
		var client_id := -1
		for id in multiplayer.get_peers():
			client_id = id
			break

		combat.network_mode = "host"
		combat.remote_peer_id = client_id
		combat.unit_owner_peer_by_index = {0: host_id, 1: client_id}

		var player_team: Array[CreatureData] = [demo_creature_slime.duplicate(true), demo_creature_lobo.duplicate(true)]
		var enemy_team: Array[CreatureData] = [monster.creature.duplicate(true)]
		combat.start_combat(player_team, enemy_team)

		rpc_start_coop_combat.rpc_id(client_id, host_id, client_id)
		return

	var player_team: Array[CreatureData] = GameState.player.inventory.tamed_creatures
	var enemy_team: Array[CreatureData] = [monster.creature.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

## So' o CLIENTE recebe isso. O nome/especie exibido da criatura inimiga
## (o monstro selvagem) e' so' um placeholder aqui — combat.gd ja sincroniza
## o nome de verdade no primeiro rpc_apply_state(), entao nao precisa bater
## exatamente com o monstro real do host.
@rpc("authority", "call_remote", "reliable")
func rpc_start_coop_combat(host_id: int, client_id: int) -> void:
	if player != null:
		player.set_physics_process(false)

	var combat := combat_scene.instantiate()
	combat.name = "Combat"
	add_child(combat)
	combat.network_mode = "client"
	combat.remote_peer_id = host_id
	combat.unit_owner_peer_by_index = {0: host_id, 1: client_id}
	combat.finished.connect(_on_client_combat_finished.bind(combat))

	var player_team: Array[CreatureData] = [demo_creature_slime.duplicate(true), demo_creature_lobo.duplicate(true)]
	var enemy_team: Array[CreatureData] = [demo_creature_slime.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

func _on_client_combat_finished(_victory: bool, combat: CanvasLayer) -> void:
	combat.queue_free()
	if player != null:
		player.set_physics_process(true)

## Chamado sempre que QUALQUER combate comeca (debug, selvagem solo, ou coop
## quando somos o host): pausa nosso proprio avatar, todas as criaturas
## selvagens (fisica) e o gerador periodico — nada se move nem nasce
## enquanto uma luta estiver rolando. O avatar do OUTRO jogador (se houver)
## e' pausado do lado dele mesmo, dentro de rpc_start_coop_combat().
func _enter_combat() -> void:
	in_combat = true
	player.set_physics_process(false)
	for monster in wild_monsters:
		if is_instance_valid(monster):
			monster.set_physics_process(false)
	if wild_spawn_timer != null:
		wild_spawn_timer.paused = true

## defeated_monster e' null pro combate de debug (essa criatura nao existe no mapa).
func _on_combat_finished(_victory: bool, combat: CanvasLayer, defeated_monster: CharacterBody2D) -> void:
	combat.queue_free()

	if is_instance_valid(defeated_monster):
		wild_monsters.erase(defeated_monster)
		defeated_monster.queue_free()

	player.set_physics_process(true)
	for monster in wild_monsters:
		if is_instance_valid(monster):
			monster.set_physics_process(true)

	in_combat = false
	if wild_spawn_timer != null:
		wild_spawn_timer.paused = false

func _setup_wild_spawn_timer() -> void:
	wild_spawn_timer = Timer.new()
	wild_spawn_timer.wait_time = WILD_SPAWN_INTERVAL_SECONDS
	wild_spawn_timer.one_shot = false
	wild_spawn_timer.timeout.connect(_on_wild_spawn_timer_timeout)
	add_child(wild_spawn_timer)
	wild_spawn_timer.start()

func _on_wild_spawn_timer_timeout() -> void:
	if in_combat or wild_monsters.size() >= MAX_WILD_MONSTERS:
		return

	var idx := _pick_wild_creature_index_preferring_new_type()
	var spawn_position := _find_wild_spawn_position()
	_spawn_wild_monster(wild_creature_pool[idx].duplicate(true), spawn_position, WILD_CREATURE_PATHS[idx])

## Prefere uma especie que ainda NAO esteja entre as criaturas selvagens ja
## no mapa (pra variar o que aparece); se todas as especies do pool ja
## estiverem presentes, sorteia qualquer uma.
func _pick_wild_creature_index_preferring_new_type() -> int:
	var present_species := {}
	for monster in wild_monsters:
		if is_instance_valid(monster) and monster.creature != null:
			present_species[monster.creature.species] = true

	var unused_indices: Array[int] = []
	for i in wild_creature_pool.size():
		if not present_species.has(wild_creature_pool[i].species):
			unused_indices.append(i)

	var options := unused_indices if not unused_indices.is_empty() else range(wild_creature_pool.size())
	return options[randi() % options.size()]

## Sorteia uma celula da grade longe o bastante do jogador pra' servir de
## "casa" de uma criatura selvagem nova. Depois de algumas tentativas sem
## sucesso, cai pro canto oposto ao spawn inicial (sempre retorna uma posicao
## valida, nunca null).
func _find_wild_spawn_position() -> Vector2:
	for attempt in 20:
		var cell := Vector2i(randi() % grid_size, randi() % grid_size)
		var candidate_pos := _grid_to_iso(cell.x, cell.y)
		if candidate_pos.distance_to(player.position) >= MIN_SPAWN_DISTANCE_FROM_PLAYER:
			return candidate_pos
	return _grid_to_iso(grid_size - 1, 0)

## Espalha pedras e arvores (SceneryProp) pelas celulas da grade isometrica,
## como obstaculos/decoracao que colidem com o jogador. Puramente visual/de
## colisao no overworld — nao ha altura aqui, so no grid tatico de combate.
## Em multiplayer, so' o host sorteia; o cliente recebe a MESMA lista pronta
## por RPC (uma vez so', no inicio — cenario nao se move, entao nao precisa
## de sincronizacao continua como o monstro selvagem).
func _spawn_scenery() -> void:
	var occupied := {}
	var center := grid_size / 2
	occupied[Vector2i(center, center)] = true
	occupied[Vector2i(2, grid_size - 2)] = true

	var prop_count := randi_range(SCENERY_MIN_PROPS, SCENERY_MAX_PROPS)
	var attempts := 0
	var placed := 0
	var placed_props := []
	while placed < prop_count and attempts < prop_count * 20:
		attempts += 1
		var cell := Vector2i(randi() % grid_size, randi() % grid_size)
		if occupied.has(cell):
			continue
		occupied[cell] = true

		var kind: int = SceneryProp.Kind.PEDRA if randf() < 0.5 else SceneryProp.Kind.ARVORE
		_place_scenery_prop(kind, cell)
		placed_props.append({"kind": kind, "cell": [cell.x, cell.y]})
		placed += 1

	if _is_multiplayer_active():
		rpc_spawn_scenery.rpc(placed_props)

func _place_scenery_prop(kind: int, cell: Vector2i) -> void:
	var prop := SceneryProp.new()
	prop.kind = kind
	prop.position = _grid_to_iso(cell.x, cell.y)
	prop.z_index = int(prop.position.y)
	add_child(prop)

## So' o CLIENTE recebe isso.
@rpc("authority", "call_remote", "reliable")
func rpc_spawn_scenery(props: Array) -> void:
	for entry in props:
		var d: Dictionary = entry
		var cell := Vector2i(int(d["cell"][0]), int(d["cell"][1]))
		_place_scenery_prop(int(d["kind"]), cell)

func _build_ground() -> void:
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -100
	add_child(ground)

	for row in range(grid_size):
		for col in range(grid_size):
			var tile := Polygon2D.new()
			var hw := tile_width / 2.0
			var hh := tile_height / 2.0
			tile.polygon = PackedVector2Array([
				Vector2(0, -hh),
				Vector2(hw, 0),
				Vector2(0, hh),
				Vector2(-hw, 0),
			])
			var is_even := (row + col) % 2 == 0
			tile.color = Color(0.36, 0.62, 0.36) if is_even else Color(0.31, 0.55, 0.31)
			tile.position = _grid_to_iso(col, row)
			ground.add_child(tile)

func _grid_to_iso(col: int, row: int) -> Vector2:
	var x := (col - row) * (tile_width / 2.0)
	var y := (col + row) * (tile_height / 2.0)
	return Vector2(x, y)

func _place_player() -> void:
	player = player_scene.instantiate()
	var center := grid_size / 2
	player.position = _grid_to_iso(center, center)
	add_child(player)
