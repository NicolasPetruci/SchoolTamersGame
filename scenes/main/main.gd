extends Node2D

const IsoMapScript := preload("res://scenes/common/iso_map.gd")

@export var grid_size: int = 12
@export var tile_width: float = 64.0
@export var tile_height: float = 32.0

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var bag_ui_scene: PackedScene = preload("res://scenes/bag_ui/bag_ui.tscn")
var combat_scene: PackedScene = preload("res://scenes/combat/combat.tscn")
var wild_monster_scene: PackedScene = preload("res://scenes/wild_monster/wild_monster.tscn")
## Story 4.3: aviso e diálogo do ponto de volta, o lugar-porta, a faixa do
## calendário (e o banner da semana) e a viagem de volta à escola.
const SchoolPlaceScript := preload("res://scenes/school/school_place.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")
const TravelTransitionScript := preload("res://scenes/common/travel_transition.gd")
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")
const ExplorationScript := preload("res://systems/exploration/exploration.gd")
const TravelRulesScript := preload("res://systems/exploration/travel_rules.gd")
const HUB_SCENE := "res://scenes/school/school_hub.tscn"

## Células reservadas da região (Story 4.3). O cenário e os selvagens as evitam.
## A incubadora, o estábulo e o curandeiro saíram daqui para o hub da escola, mas
## as células deles CONTINUAM reservadas (e as duas das estações puladas no
## sorteio dos selvagens): o sorteio do Dice.world do cenário e dos selvagens
## depende delas, e mudá-las muda o hash das fumaças. Valem para o grid_size
## padrão (12) do main.tscn.
const RESERVED_CENTER := Vector2i(6, 6)
const RESERVED_WILD_START := Vector2i(2, 10)
## Antigo curandeiro: hoje o ponto de volta para a escola.
const RESERVED_RETURN_POINT := Vector2i(9, 3)
## Ao lado do ponto de volta: onde o aluno chega da escola.
const RESERVED_ARRIVAL := Vector2i(8, 3)
const RESERVED_OLD_INCUBATOR := Vector2i(9, 6)
const RESERVED_OLD_STABLE := Vector2i(6, 10)
## So' pra' ler o enum Outcome de combat.gd (ver _on_combat_finished).
const CombatScript := preload("res://scenes/combat/combat.gd")

## Criaturas do combate de debug, do coop e do pool selvagem: ids do
## ContentDB no BalanceConfig (debug_*_species, coop_player_species,
## wild_species_pool), criadas pela CreatureFactory (Story 1.11).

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

## "Aparicao de ninhada": chance de um encontro selvagem vir com um GRUPO da
## MESMA especie (1d6, ate' 4) em vez de 1 so' — ver EncounterBuilder. So' se
## aplica ao encontro (bump em combate), nao ao monstro vagando pelo mapa,
## que continua sendo sempre 1 CharacterBody2D ate' esbarrar no jogador.
## A chance de ninhada, o teto e o grupo misto vivem no BalanceConfig.

## Ambiente de luz (addon Lit, ver addons/lit) — um so por overworld, guardado
## aqui pra' poder ser "reaplicado" depois que um combate acaba (o combate tem
## seu proprio LitCanvasModulate mais escuro pra' clima de batalha, e o Lit so'
## restaura o global shader param no _enter_tree do seu proprio no; quando o
## combate e' liberado ninguem reaplica o nosso automaticamente).
var lit_ambient: LitCanvasModulate

var bag_ui: CanvasLayer
## O Caderno do Aluno (Story 4.7), só no solo; nulo no multiplayer.
var notebook_ui: NotebookUiScript
## Sempre o avatar CONTROLADO LOCALMENTE (solo: o unico; multiplayer: o
## deste peer especificamente — ver _setup_multiplayer_players()).
var player: CharacterBody2D
var wild_monsters: Array[CharacterBody2D] = []
var in_combat: bool = false
var wild_spawn_timer: Timer
var _wild_monster_next_id: int = 0

## Recarga (segundos) dada ao monstro quando a luta acaba sem vitoria ou nem
## comeca por falta de criatura viva — ver wild_monster.gd:start_cooldown.
const MONSTER_COOLDOWN_SECONDS := 5.0
## Faixa do calendário e banner de semana (Story 4.2), só no solo.
var _overworld_ui: Node
## Depois de confirmar a volta (ou desmaiar): nada mais abre nem luta até a
## troca de cena.
var _traveling := false
## Troca de cena com a transição: `func(text_key: String, scene_path: String)`.
## Vazio = a transição de verdade (TravelTransition); os testes injetam a deles.
var travel_runner := Callable()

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
	## Sem isso o sinal input_event de CollisionObject2D (usado pelo ponto de
	## volta, ver school_place.gd) nunca dispara: o Godot nao testa clique do
	## mouse contra corpos fisicos por padrao.
	get_viewport().physics_object_picking = true
	IsoGrid.bounds_size = _bounds_size()
	_setup_lighting()
	_build_ground()

	if _is_multiplayer_active():
		_setup_multiplayer_players()
	else:
		_place_player()

	_setup_bag_ui()
	## A região nunca é a escola (nem no multiplayer): sem isso um at_school
	## velho liberaria o repertório na região.
	GameState.set_at_school(false)
	## Só no solo (no multiplayer não passa dia nem se volta à escola). A
	## incubadora e o estábulo vivem no hub (Story 4.3); a contagem dos ovos é
	## do autoload Calendar (Story 4.2).
	if not _is_multiplayer_active():
		## O jogador já se registrou no _ready dele (_place_player acima).
		_overworld_ui = OverworldUiScript.new()
		add_child(_overworld_ui)
		_setup_notebook_ui()
		_spawn_return_point()

	if not _is_multiplayer_active() or multiplayer.is_server():
		_spawn_initial_wild()
		_spawn_scenery()
		_setup_wild_spawn_timer()


## Start/Tab abre o Caderno no `_input`, não no `_unhandled_input`: a Tab física também é o
## `ui_focus_next`, e a GUI a come antes do `_unhandled_input` quando algum controle tem o
## foco. Com ele aberto, o próprio Caderno (filho, que lê o `_input` antes do pai) fecha e
## marca o evento como tratado, então este `_input` nem roda e não reabre no mesmo evento.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("open_notebook") and not event.is_echo() and _can_open_notebook():
		get_viewport().set_input_as_handled()
		notebook_ui.open()
	## Story 4.8: no solo o Espaço abre o Caderno na Bolsa, sob a mesma guarda do Tab. Com ele
	## aberto, o Caderno fecha no próprio Espaço e este `_input` nem roda.
	elif event.is_action_pressed("toggle_bag") and not event.is_echo() and _can_open_notebook():
		get_viewport().set_input_as_handled()
		notebook_ui.open_on(NotebookUiScript.TAB_BAG)


func _unhandled_input(event: InputEvent) -> void:
	## A bolsa antiga só alterna onde o Caderno não existe (multiplayer).
	if event.is_action_pressed("toggle_bag") and notebook_ui == null and _can_toggle_bag():
		bag_ui.toggle()
	if event.is_action_pressed("debug_combat") and not _is_multiplayer_active() \
			and not (notebook_ui != null and notebook_ui.is_open()):
		_start_debug_combat()
	## Os comandos de debug do dia, do período e do ovo (N, P, G, H) ficam só no
	## hub (Story 4.3): explorando o tempo não passa.


## A bolsa só alterna com o mapa livre: sem viagem em andamento, diálogo,
## transição ou outra tela que segure o avatar.
func _can_toggle_bag() -> bool:
	return not _traveling and OverworldUiScript.bag_toggle_allowed(get_tree())


## O Caderno abre só no solo, fora de combate e de viagem, com o mapa livre (sem
## bolsa, diálogo, transição nem banner de semana na tela).
func _can_open_notebook() -> bool:
	if notebook_ui == null or notebook_ui.is_open() or _is_multiplayer_active():
		return false
	if in_combat or _traveling or GameState.player == null:
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	if _overworld_ui != null and _overworld_ui.has_banner():
		return false
	return OverworldUiScript.notebook_allowed(get_tree())


func _setup_notebook_ui() -> void:
	notebook_ui = NotebookUiScript.new()
	add_child(notebook_ui)
	notebook_ui.opened.connect(_on_notebook_ui_opened)
	notebook_ui.closed.connect(_on_notebook_ui_closed)


## Com o Caderno aberto o mundo para: avatar, monstros e o timer de surgimento. Não mexe
## na luz, na faixa nem nos diálogos.
func _on_notebook_ui_opened() -> void:
	_set_world_frozen(true)


## Fechou: tudo volta, menos se há combate (ele congelou o mundo e o descongela sozinho).
func _on_notebook_ui_closed() -> void:
	if in_combat:
		return
	_set_world_frozen(false)


func _set_world_frozen(frozen: bool) -> void:
	if player != null:
		player.set_physics_process(not frozen)
	for monster in wild_monsters:
		if is_instance_valid(monster):
			monster.set_physics_process(not frozen)
	if wild_spawn_timer != null:
		wild_spawn_timer.paused = frozen


func _setup_bag_ui() -> void:
	bag_ui = bag_ui_scene.instantiate()
	add_child(bag_ui)


## Ponto de volta para a escola (Story 4.3), no lugar do antigo curandeiro: o
## mesmo lugar-porta do hub. Só no solo (o multiplayer não troca de cena).
func _spawn_return_point() -> void:
	var point: StaticBody2D = SchoolPlaceScript.new()
	point.place_id = &"dock_return"
	var cell := _return_point_cell()
	point.position = _grid_to_iso(cell.x, cell.y)
	point.z_index = int(point.position.y)
	point.can_open = _can_open_return_point
	point.open_requested.connect(_on_return_point_open_requested)
	add_child(point)


## O ponto de volta só abre sem combate, sem viagem em andamento e sem outro
## menu do mapa (bolsa, diálogo).
func _can_open_return_point() -> bool:
	if in_combat or _traveling or GameState.player == null:
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	if notebook_ui != null and notebook_ui.is_open():
		return false
	return not OverworldUiScript.dialog_open(get_tree())


func _on_return_point_open_requested() -> void:
	if _can_open_return_point():
		_open_choice(tr("TRAVEL.RETURN_PROMPT"), [tr("COMMON.YES"), tr("COMMON.NO")], _on_return_dialog_chosen)


## Sim: a volta gasta os períodos da exploração (e da viagem, em dia sem aula) e
## leva ao cais do hub pela transição.
func _on_return_dialog_chosen(index: int) -> void:
	## Um Enter na luta nunca vira "Sim": em combate a volta não acontece.
	if index != 0 or _traveling or in_combat:
		return
	_traveling = true
	_defer_week_banner()
	ExplorationScript.come_back(GameState.player)
	GameState.travel_arrival = TravelArrivalScript.SCHOOL_DOCK
	_go_to_scene("TRAVEL.ARRIVING", HUB_SCENE)


## A semana que virar daqui até a troca de cena é mostrada no hub, não aqui.
func _defer_week_banner() -> void:
	if _overworld_ui != null:
		_overworld_ui.defer_banners = true


## Troca de cena pela transição, ou pelo `travel_runner` injetado (testes).
func _go_to_scene(text_key: String, scene_path: String) -> void:
	if travel_runner.is_valid():
		travel_runner.call(text_key, scene_path)
	else:
		TravelTransitionScript.go(get_tree(), text_key, scene_path)


## Abre um ChoiceDialog; `on_chosen` recebe o índice (-1 = cancelado).
func _open_choice(text: String, options: Array[String], on_chosen: Callable = Callable()) -> void:
	OverworldUiScript.open_choice(self, text, options, on_chosen)


## Aviso de uma linha com OK. Não empilha: com outro diálogo aberto, não abre.
func _show_notice(text: String) -> void:
	if OverworldUiScript.dialog_open(get_tree()):
		return
	_open_choice(text, [tr("COMMON.OK")])


## Derrota total no solo (FR40): o aluno acorda no dormitório da escola na manhã
## do dia seguinte, com o time curado (Exploration.faint), e o hub avisa que o
## resto do dia foi perdido. A volta passa pela transição.
func _faint() -> void:
	if _traveling:
		return
	_traveling = true
	_defer_week_banner()
	ExplorationScript.faint(GameState.player)
	GameState.travel_arrival = TravelArrivalScript.SCHOOL_DORM
	_go_to_scene("TRAVEL.WAKING", HUB_SCENE)


func _start_debug_combat() -> void:
	## Nem com a viagem em andamento nem com um diálogo aberto (o diálogo
	## comeria o ui_accept e o ui_cancel da luta).
	if in_combat or _traveling or OverworldUiScript.dialog_open(get_tree()):
		return
	var config := BalanceConfig.current()
	var player_creature := CreatureFactory.from_species(config.debug_player_species)
	var enemy_creature := CreatureFactory.from_species(config.debug_enemy_species)
	if player_creature == null or enemy_creature == null:
		Log.error("content", "Combate de debug sem especie valida (debug_player_species/debug_enemy_species)")
		return
	_enter_combat()

	var combat := combat_scene.instantiate()
	add_child(combat)
	combat.finished.connect(_on_combat_finished.bind(combat, null))

	var player_team: Array[CreatureData] = [player_creature]
	var enemy_team: Array[CreatureData] = [enemy_creature]
	if not _is_multiplayer_active():
		combat.student = _current_student()
	combat.start_combat(player_team, enemy_team)

## Aluno do jogador para o combate solo (Story 2.3); null sem jogador ou sem
## aluno (save de antes da 2.1, fumaças que abrem o main.tscn direto).
func _current_student() -> StudentData:
	if GameState.player == null:
		return null
	return GameState.player.student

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

## Espécie desconhecida (id errado no BalanceConfig): não spawna (o
## ContentDB já registrou o erro) e devolve null.
func _spawn_wild_monster(species_id: StringName, spawn_position: Vector2) -> CharacterBody2D:
	var creature := CreatureFactory.from_species(species_id)
	if creature == null:
		return null
	var monster := wild_monster_scene.instantiate()
	monster.name = "WildMonster%d" % _wild_monster_next_id
	monster.creature = creature
	monster.position = spawn_position
	monster.player_bumped.connect(_on_wild_monster_bumped.bind(monster))
	wild_monsters.append(monster)
	add_child(monster)

	if _is_multiplayer_active():
		rpc_spawn_wild_monster.rpc(_wild_monster_next_id, String(species_id), spawn_position)

	_wild_monster_next_id += 1
	return monster

## So' o CLIENTE recebe isso. Cria uma copia NAO-autoritativa (wild_monster.gd
## ja se desliga de simular fisica/IA quando nao e' o host) so' pra existir
## visualmente e receber a posicao via wild_monster.gd:rpc_receive_position.
@rpc("authority", "call_remote", "reliable")
func rpc_spawn_wild_monster(id: int, species_id: String, spawn_position: Vector2) -> void:
	var creature := CreatureFactory.from_species(StringName(species_id))
	if creature == null:
		return
	var monster := wild_monster_scene.instantiate()
	monster.name = "WildMonster%d" % id
	monster.creature = creature
	monster.position = spawn_position
	add_child(monster)

## So' o HOST chama isso (bump so' e' detectado no lado autoritativo do
## monstro). Em multiplayer monta uma luta COOP (as 2 criaturas fixas dos
## jogadores contra o monstro, que fica sem dono = IA — ver combat.gd) e
## avisa o cliente via RPC pra montar a mesma luta do lado dele.
func _has_living_tamed_creature() -> bool:
	return GameState.player != null and TravelRulesScript.has_living_team(GameState.player.inventory)

func _on_wild_monster_bumped(monster: CharacterBody2D) -> void:
	## Com varios monstros vagando (ate' MAX_WILD_MONSTERS), mais de um podia
	## esbarrar no jogador no MESMO frame de fisica antes do primeiro conseguir
	## pausar tudo — cada esbarrao emitia player_bumped, entao o segundo
	## disparava OUTRO combate por cima do primeiro. in_combat vira true de
	## forma sincrona dentro de _enter_combat(), entao esse guard basta.
	if in_combat or _traveling:
		return
	## Com um diálogo aberto (o ponto de volta, um aviso) a luta não começa: ele
	## comeria o ui_accept e o ui_cancel do combate.
	if OverworldUiScript.dialog_open(get_tree()):
		return

	## Solo sem nenhuma criatura viva: nem comeca a luta (antes virava derrota
	## instantanea que ainda apagava o monstro). Checado ANTES de _enter_combat
	## pra' nao pausar nada que depois precisasse ser restaurado.
	if not _is_multiplayer_active() and not _has_living_tamed_creature():
		monster.start_cooldown(MONSTER_COOLDOWN_SECONDS)
		_show_notice(tr("REGION.TEAM_EXHAUSTED"))
		return

	if not _is_multiplayer_active():
		_start_solo_combat(monster.creature.species_id, [], monster)
		return

	var combat := _open_combat(monster)
	var host_id := multiplayer.get_unique_id()
	var client_id := -1
	for id in multiplayer.get_peers():
		client_id = id
		break

	combat.network_mode = "host"
	combat.remote_peer_id = client_id
	combat.unit_owner_peer_by_index = {0: host_id, 1: client_id}

	var player_team: Array[CreatureData] = []
	for id in BalanceConfig.current().coop_player_species:
		var ally := CreatureFactory.from_species(id)
		if ally != null:
			player_team.append(ally)
	var enemy_team: Array[CreatureData] = [monster.creature.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

	rpc_start_coop_combat.rpc_id(client_id, host_id, client_id)

## Congela o mundo e põe o combate na tela, ainda sem os times. `wild_monster`
## é o monstro que esbarrou; nulo no encontro escondido (Story 5.2).
func _open_combat(wild_monster: CharacterBody2D) -> CanvasLayer:
	_enter_combat()

	var combat := combat_scene.instantiate()
	combat.name = "Combat"
	add_child(combat)
	combat.finished.connect(_on_combat_finished.bind(combat, wild_monster))
	return combat

## Começo da luta solo, do esbarrão e do encontro escondido: o time domado contra
## o grupo da espécie, com os extras do misto tirados de `extras_pool` (vazio =
## o pool selvagem).
func _start_solo_combat(species_id: StringName, extras_pool: Array[StringName], wild_monster: CharacterBody2D = null) -> CanvasLayer:
	var combat := _open_combat(wild_monster)
	var player_team: Array[CreatureData] = GameState.player.inventory.tamed_creatures
	var enemy_team := EncounterBuilder.build(species_id, Dice.world, null, extras_pool)
	if enemy_team.is_empty() and wild_monster != null:
		## Monstro sem espécie conhecida: luta contra ele mesmo, em vez de uma
		## vitória instantânea sem inimigos.
		Log.warn("content", "Encontro sem especie conhecida ('%s'); usando o proprio monstro" % species_id)
		enemy_team.append(wild_monster.creature.duplicate(true))
	_prepare_enemy_team(enemy_team)
	combat.student = _current_student()
	## Story 5.4: só o encontro com selvagens aceita ajudante.
	combat.wild_fight = true
	combat.start_combat(player_team, enemy_team)
	return combat

## Gancho para ajustar o grupo inimigo depois de montado e antes da luta: só a
## região usa (o sexo das criaturas, Story 5.3). Aqui não gasta rolagem.
func _prepare_enemy_team(_enemy_team: Array[CreatureData]) -> void:
	pass

## So' o CLIENTE recebe isso. O nome/especie exibido da criatura inimiga
## (o monstro selvagem) e' so' um placeholder aqui — combat.gd ja sincroniza
## o nome de verdade no primeiro rpc_apply_state(), entao nao precisa bater
## exatamente com o monstro real do host.
@rpc("authority", "call_remote", "reliable")
func rpc_start_coop_combat(host_id: int, client_id: int) -> void:
	_close_bag_for_combat()
	if player != null:
		player.set_physics_process(false)
	_set_all_torches_enabled(false)

	var combat := combat_scene.instantiate()
	combat.name = "Combat"
	add_child(combat)
	combat.network_mode = "client"
	combat.remote_peer_id = host_id
	combat.unit_owner_peer_by_index = {0: host_id, 1: client_id}
	combat.finished.connect(_on_client_combat_finished.bind(combat))

	## Placeholder: o estado real chega no primeiro rpc_apply_state do host.
	var player_team: Array[CreatureData] = []
	for id in BalanceConfig.current().coop_player_species:
		var ally := CreatureFactory.from_species(id)
		if ally != null:
			player_team.append(ally)
	var enemy_team: Array[CreatureData] = []
	var placeholder := CreatureFactory.from_species(BalanceConfig.current().coop_client_enemy_placeholder)
	if placeholder != null:
		enemy_team.append(placeholder)
	combat.start_combat(player_team, enemy_team)

func _on_client_combat_finished(_victory: bool, combat: CanvasLayer) -> void:
	combat.queue_free()
	_restore_overworld_ambient()
	_set_all_torches_enabled(true)
	if player != null:
		player.set_physics_process(true)

## Chamado sempre que QUALQUER combate comeca (debug, selvagem solo, ou coop
## quando somos o host): pausa nosso proprio avatar, todas as criaturas
## selvagens (fisica) e o gerador periodico — nada se move nem nasce
## enquanto uma luta estiver rolando. O avatar do OUTRO jogador (se houver)
## e' pausado do lado dele mesmo, dentro de rpc_start_coop_combat().
func _enter_combat() -> void:
	## O Caderno fecha antes: o descongelar dele roda ainda fora do combate, e depois
	## o combate congela o mundo sem briga.
	if notebook_ui != null and notebook_ui.is_open():
		notebook_ui.close()
	in_combat = true
	## Qualquer diálogo ainda aberto sai da frente, como cancelado.
	OverworldUiScript.cancel_dialogs(get_tree())
	if _overworld_ui != null:
		_overworld_ui.enter_combat()
	_close_bag_for_combat()
	player.set_physics_process(false)
	_set_all_torches_enabled(false)
	for monster in wild_monsters:
		if is_instance_valid(monster):
			monster.set_physics_process(false)
	if wild_spawn_timer != null:
		wild_spawn_timer.paused = true

## Bolsa do overworld (e o repertório por cima dela, Story 2.6) fecham quando a
## luta começa: nada de menu do mapa por cima do combate. Fecha antes de
## congelar o avatar (o repertório descongela ao fechar).
func _close_bag_for_combat() -> void:
	if bag_ui != null:
		bag_ui.close()

## A luz do addon Lit e' global (nao respeita CanvasLayer — ver
## light_packer.gd), entao a tocha de QUALQUER avatar (o nosso ou, em
## multiplayer, o do outro jogador) continuaria vazando pra' tela do combate
## se nao fosse desligada explicitamente. Reaplicado em todo handler de fim
## de combate (ver _on_combat_finished/_on_client_combat_finished).
func _set_all_torches_enabled(value: bool) -> void:
	for player_node in get_tree().get_nodes_in_group("player"):
		if player_node.has_method("set_torch_enabled"):
			player_node.set_torch_enabled(value)

## wild_monster e' null no combate de debug e no encontro escondido (nenhum dos
## dois existe no mapa); o desmaio do encontro e' da regiao (region.gd).
## O monstro so' sai do mapa na VITORIA; fuga/derrota deixam ele com recarga.
## Solo le combat.outcome (distingue fuga de derrota); o host coop so' tem o
## bool (sem desmaio nem troca no coop — nao sincronizados).
func _on_combat_finished(victory: bool, combat: CanvasLayer, wild_monster: CharacterBody2D) -> void:
	var outcome: int = combat.outcome
	combat.queue_free()
	_restore_overworld_ambient()
	_set_all_torches_enabled(true)

	player.set_physics_process(true)
	for monster in wild_monsters:
		if is_instance_valid(monster):
			monster.set_physics_process(true)

	in_combat = false
	if _overworld_ui != null:
		_overworld_ui.exit_combat()
	if wild_spawn_timer != null:
		wild_spawn_timer.paused = false

	if not is_instance_valid(wild_monster):
		return

	var monster_defeated := victory
	if not _is_multiplayer_active():
		monster_defeated = outcome == CombatScript.Outcome.VITORIA

	if monster_defeated:
		wild_monsters.erase(wild_monster)
		wild_monster.queue_free()
		return

	wild_monster.start_cooldown(MONSTER_COOLDOWN_SECONDS)
	if not _is_multiplayer_active() and outcome == CombatScript.Outcome.DERROTA:
		_faint()

## O combate tem seu proprio LitCanvasModulate (mais escuro); ao ser liberado
## ninguem reaplica o nosso automaticamente (Lit so' publica o global shader
## param no _enter_tree/em mudanca de propriedade), entao a escuridao do
## combate ficaria "grudada" no overworld sem isso.
func _restore_overworld_ambient() -> void:
	if lit_ambient != null:
		lit_ambient.color = lit_ambient.color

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

	var species_id := _pick_wild_species_preferring_new()
	if species_id == &"":
		return
	var spawn_position := _find_wild_spawn_position()
	_spawn_wild_monster(species_id, spawn_position)

## Prefere uma especie que ainda NAO esteja entre as criaturas selvagens ja
## no mapa (pra variar o que aparece); se todas as especies do pool ja
## estiverem presentes, sorteia qualquer uma.
func _pick_wild_species_preferring_new() -> StringName:
	var pool := BalanceConfig.current().wild_species_pool
	if pool.is_empty():
		return &""
	var present_species := {}
	for monster in wild_monsters:
		if is_instance_valid(monster) and monster.creature != null:
			present_species[monster.creature.species_id] = true

	var unused: Array[StringName] = []
	for id in pool:
		if not present_species.has(id):
			unused.append(id)

	var options: Array[StringName] = unused if not unused.is_empty() else pool
	return options[Dice.world.randi_range(0, options.size() - 1)]

## Sorteia uma celula da grade longe o bastante do jogador pra' servir de
## "casa" de uma criatura selvagem nova. Depois de algumas tentativas sem
## sucesso, cai pro canto oposto ao spawn inicial (sempre retorna uma posicao
## valida, nunca null).
func _find_wild_spawn_position() -> Vector2:
	for attempt in 20:
		var cell := Vector2i(Dice.world.randi_range(0, grid_size - 1), Dice.world.randi_range(0, grid_size - 1))
		var candidate_pos := _grid_to_iso(cell.x, cell.y)
		if cell == RESERVED_OLD_INCUBATOR or cell == RESERVED_OLD_STABLE:
			continue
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
	occupied[RESERVED_CENTER] = true
	occupied[RESERVED_WILD_START] = true
	## Ponto de volta (antigo curandeiro) e a célula ao lado, onde o aluno chega
	## da escola: sem pedra/árvore para ele não nascer preso.
	occupied[RESERVED_RETURN_POINT] = true
	occupied[RESERVED_ARRIVAL] = true
	## Antigas estações da incubadora e do estábulo (hoje no hub): continuam
	## reservadas para o sorteio não mudar.
	occupied[RESERVED_OLD_INCUBATOR] = true
	occupied[RESERVED_OLD_STABLE] = true

	var prop_count := Dice.world.randi_range(SCENERY_MIN_PROPS, SCENERY_MAX_PROPS)
	var attempts := 0
	var placed := 0
	var placed_props := []
	while placed < prop_count and attempts < prop_count * 20:
		attempts += 1
		var cell := Vector2i(Dice.world.randi_range(0, grid_size - 1), Dice.world.randi_range(0, grid_size - 1))
		if occupied.has(cell):
			continue
		occupied[cell] = true

		var kind: int = SceneryProp.Kind.PEDRA if Dice.world.randf() < 0.5 else SceneryProp.Kind.ARVORE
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

## Fonte de escuridao ambiente do overworld — o addon Lit substitui o
## CanvasModulate nativo por isso (ver addons/lit/nodes/lit_canvas_modulate.gd).
## Tom de anoitecer discreto: da' pra' ver o mapa inteiro sem luz nenhuma, mas
## a luz do jogador (ver player.gd) se destaca de verdade contra o fundo.
func _setup_lighting() -> void:
	lit_ambient = LitCanvasModulate.new()
	lit_ambient.color = Color(0.34, 0.34, 0.42)
	lit_ambient.ambient_energy = 1.0
	add_child(lit_ambient)

## Verde de grama: extremos do gradiente de ruido abaixo (nao alternancia
## tipo xadrez — ver _build_ground). Nao ha tileset de terreno no projeto (so'
## icones de item, ver tiles/*.png/tilemap/RPG_Fantasy_Starter_Pack.png), esse
## e' o jeito escolhido de dar uma variacao mais organica sem arte nova.
const GROUND_COLOR_LOW := Color(0.27, 0.48, 0.26)
const GROUND_COLOR_HIGH := Color(0.44, 0.70, 0.40)

func _build_ground() -> void:
	## Ruido suave (Perlin/simplex via FastNoiseLite) em vez de alternancia
	## tipo xadrez — manchas organicas de grama mais clara/escura, parecido
	## com variacao natural de terreno em vez de um padrao mecanico repetido.
	## A malha em si e' do IsoMap (comum ao hub); o unico sorteio (a seed do
	## ruido) fica aqui, na mesma ordem de antes.
	var noise := FastNoiseLite.new()
	noise.seed = Dice.world.randi()
	noise.frequency = 0.18
	IsoMapScript.build_ground(self, grid_size, Vector2(tile_width, tile_height), _ground_color.bind(noise))


## Cor da célula pelo ruído: entre o verde escuro e o claro.
func _ground_color(col: int, row: int, noise: FastNoiseLite) -> Color:
	var shade := (noise.get_noise_2d(col, row) + 1.0) / 2.0
	return GROUND_COLOR_LOW.lerp(GROUND_COLOR_HIGH, shade)


func _grid_to_iso(col: int, row: int) -> Vector2:
	var x := (col - row) * (tile_width / 2.0)
	var y := (col + row) * (tile_height / 2.0)
	return Vector2(x, y)

## Ganchos do mapa (Story 5.1): a região (region.gd) herda este script e só troca
## o chão (_build_ground), o cenário (_spawn_scenery), o surgimento (que ela
## desliga, Story 5.2) e estes.

## Lado da grade em que o avatar e os monstros ficam presos.
func _bounds_size() -> int:
	return IsoGrid.GRID_SIZE


func _return_point_cell() -> Vector2i:
	return RESERVED_RETURN_POINT


## Onde o aluno aparece: chegando da escola, ao lado do ponto de volta.
func _start_cell() -> Vector2i:
	if GameState.travel_arrival == TravelArrivalScript.REGION:
		return RESERVED_ARRIVAL
	return RESERVED_CENTER


## O monstro que já começa no mapa (solo/host).
func _spawn_initial_wild() -> void:
	_spawn_wild_monster(BalanceConfig.current().initial_wild_species, _grid_to_iso(2, grid_size - 2))


## Posição inicial do avatar: o centro; chegando da escola (Story 4.3), ao lado
## do ponto de volta (o mapa decide, o player.gd só reaproveita o jogador).
func _place_player() -> void:
	player = player_scene.instantiate()
	var start := _start_cell()
	player.position = _grid_to_iso(start.x, start.y)
	add_child(player)
	GameState.travel_arrival = TravelArrivalScript.NONE
