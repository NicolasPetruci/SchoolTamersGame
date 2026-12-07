extends Node2D

const LitReceiver := preload("res://common/lit_receiver.gd")

@export var grid_size: int = 12
@export var tile_width: float = 64.0
@export var tile_height: float = 32.0

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var bag_ui_scene: PackedScene = preload("res://scenes/bag_ui/bag_ui.tscn")
var combat_scene: PackedScene = preload("res://scenes/combat/combat.tscn")
var wild_monster_scene: PackedScene = preload("res://scenes/wild_monster/wild_monster.tscn")
const healer_npc_script := preload("res://scenes/main/healer_npc.gd")
## Story 3.2: estação e tela da incubadora (só no solo).
const IncubatorStationScript := preload("res://scenes/main/incubator_station.gd")
const IncubatorUIScene := preload("res://scenes/incubator/incubator_ui.tscn")
const StableStationScript := preload("res://scenes/main/stable_station.gd")
const StableUIScene := preload("res://scenes/stable/stable_ui.tscn")
## Story 4.2: faixa do calendário e banner "NOVA SEMANA" (só no solo).
const CalendarStripScript := preload("res://scenes/hud/calendar_strip.gd")
const WeekBannerScript := preload("res://scenes/hud/week_banner.gd")
## Grupo do dialog do curandeiro e do aviso: a incubadora não abre por cima.
const OVERWORLD_DIALOG_GROUP := &"overworld_dialog"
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
## Sempre o avatar CONTROLADO LOCALMENTE (solo: o unico; multiplayer: o
## deste peer especificamente — ver _setup_multiplayer_players()).
var player: CharacterBody2D
var wild_monsters: Array[CharacterBody2D] = []
var in_combat: bool = false
var wild_spawn_timer: Timer
var _wild_monster_next_id: int = 0
## Aviso modal aberto agora (ver _show_notice) — guardado pra' nao empilhar
## varios avisos iguais se o jogador esbarrar de novo antes de fechar.
var _notice_overlay: CanvasLayer = null

## Recarga (segundos) dada ao monstro quando a luta acaba sem vitoria ou nem
## comeca por falta de criatura viva — ver wild_monster.gd:start_cooldown.
const MONSTER_COOLDOWN_SECONDS := 5.0
## Próxima espécie do ovo de debug (tecla G, Story 3.2).
var _debug_egg_index := 0
var _debug_adornment_index := 0
## Tela da incubadora (Story 3.2), criada com a estação, só no solo.
var incubator_ui: CanvasLayer
## Tela do estábulo (Story 3.4), criada com a estação, só no solo.
var stable_ui: CanvasLayer
## Faixa do calendário e banner de semana (Story 4.2), só no solo.
var calendar_strip: CanvasLayer
var _week_banner: CanvasLayer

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
	## Sem isso o sinal input_event de CollisionObject2D (usado pelo NPC
	## curandeiro pra' detectar clique — ver healer_npc.gd) nunca dispara: o
	## Godot nao testa clique do mouse contra corpos fisicos por padrao.
	get_viewport().physics_object_picking = true
	_setup_lighting()
	_build_ground()

	if _is_multiplayer_active():
		_setup_multiplayer_players()
	else:
		_place_player()

	_setup_bag_ui()
	_spawn_healer_npc()
	## Story 3.2: incubadora e estábulo só no solo (no multiplayer não passa dia).
	## A contagem dos ovos é do autoload Calendar (Story 4.2), não da cena.
	if not _is_multiplayer_active():
		_spawn_incubator_station()
		_spawn_stable_station()
		## O jogador já se registrou no _ready dele (_place_player acima).
		calendar_strip = CalendarStripScript.new()
		add_child(calendar_strip)
		calendar_strip.refresh(GameState.player)
		GameEvents.week_started.connect(_on_game_events_week_started)

	if not _is_multiplayer_active() or multiplayer.is_server():
		_spawn_wild_monster(BalanceConfig.current().initial_wild_species, _grid_to_iso(2, grid_size - 2))
		_spawn_scenery()
		_setup_wild_spawn_timer()

func _exit_tree() -> void:
	if GameEvents.week_started.is_connected(_on_game_events_week_started):
		GameEvents.week_started.disconnect(_on_game_events_week_started)


## Banner de nova semana: um por vez e não nasce durante um combate (o
## `_enter_combat` libera o que já estiver na tela).
func _on_game_events_week_started(week: int) -> void:
	if in_combat or is_instance_valid(_week_banner):
		return
	_week_banner = WeekBannerScript.new()
	add_child(_week_banner)
	_week_banner.setup(week)


func _unhandled_input(event: InputEvent) -> void:
	## Com a incubadora aberta o Espaço é ui_accept dela, não a bolsa (Story 3.2).
	## Idem com o estábulo (Story 3.4).
	if event.is_action_pressed("toggle_bag") and not _station_ui_open():
		bag_ui.toggle()
	if event.is_action_pressed("debug_combat") and not _is_multiplayer_active():
		_start_debug_combat()
	## Story 3.2: comandos de debug do dia, do período (P, 4.2) e do ovo (o console F1 ainda não existe).
	## Revisão da 3.2: nada de debug com a incubadora ou outro menu aberto.
	if OS.is_debug_build() and not _is_multiplayer_active() and not in_combat and GameState.player != null 			and get_tree().get_first_node_in_group(&"blocks_player_movement") == null 			and not _overworld_dialog_open():
		if event.is_action_pressed("debug_day_next"):
			var day := DayDriver.next_day(GameState.player)
			Log.info("calendar", "Debug: manhã do dia %d" % day)
		elif event.is_action_pressed("debug_period_next"):
			## Story 4.2: avança um período (o log "Dia N, período" é do Calendar).
			Calendar.advance_period(GameState.player)
		elif event.is_action_pressed("debug_give_egg"):
			var egg := DayDriver.give_egg(GameState.player, _debug_egg_index)
			_debug_egg_index += 1
			if egg != null:
				Log.info("eggs", "Ovo de debug: %s" % egg.species_id)
		elif event.is_action_pressed("debug_give_adornment"):
			## Story 3.3: adorno de debug (a loja é da Story 4.9).
			var adornment := DayDriver.give_adornment(GameState.player, _debug_adornment_index)
			_debug_adornment_index += 1
			if adornment != null:
				Log.info("eggs", "Adorno de debug: %s" % adornment.id)


## Story 3.2: a incubadora fica numa estação fixa até o hub da escola (4.3),
## no molde do curandeiro — posição determinística, sem RPC, só no solo.
func _spawn_incubator_station() -> void:
	incubator_ui = IncubatorUIScene.instantiate()
	add_child(incubator_ui)
	var station: StaticBody2D = IncubatorStationScript.new()
	var cell := _incubator_cell()
	station.position = _grid_to_iso(cell.x, cell.y)
	station.z_index = int(station.position.y)
	station.can_open = _can_open_station
	station.open_requested.connect(func() -> void:
		if _can_open_station():
			incubator_ui.open(GameState.player))
	add_child(station)


## Story 3.4: o estábulo fica numa estação fixa ao lado da incubadora até o
## hub da escola (4.3), com as mesmas guardas — posição determinística, sem
## RPC, só no solo.
func _spawn_stable_station() -> void:
	stable_ui = StableUIScene.instantiate()
	add_child(stable_ui)
	var station: StaticBody2D = StableStationScript.new()
	var cell := _stable_cell()
	station.position = _grid_to_iso(cell.x, cell.y)
	station.z_index = int(station.position.y)
	station.can_open = _can_open_station
	station.open_requested.connect(func() -> void:
		if _can_open_station():
			stable_ui.open(GameState.player))
	add_child(station)


## Célula da estação da incubadora (sem pedra/árvore nem selvagem nela).
func _incubator_cell() -> Vector2i:
	return Vector2i(grid_size - 3, 6)


## Célula da estação do estábulo (Story 3.4; sem pedra/árvore nem selvagem nela).
## Revisão da 3.4: longe da incubadora e do curandeiro (mais de 2 × 80 px), para
## o E perto de uma estação não abrir a outra.
func _stable_cell() -> Vector2i:
	return Vector2i(grid_size - 6, grid_size - 2)


## Uma das telas das estações (incubadora ou estábulo) está aberta.
func _station_ui_open() -> bool:
	return (incubator_ui != null and incubator_ui.is_open()) or (stable_ui != null and stable_ui.is_open())


## A incubadora e o estábulo (3.4) só abrem sem combate e sem outro menu do mapa (bolsa,
## curandeiro, aviso, a outra estação) — revisão da 3.2.
func _can_open_station() -> bool:
	if in_combat or GameState.player == null:
		return false
	if _station_ui_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	return not _overworld_dialog_open()


## Dialog do curandeiro ou aviso abertos (layer 15).
func _overworld_dialog_open() -> bool:
	for node in get_tree().get_nodes_in_group(OVERWORLD_DIALOG_GROUP):
		if not node.is_queued_for_deletion():
			return true
	return false

func _setup_bag_ui() -> void:
	bag_ui = bag_ui_scene.instantiate()
	add_child(bag_ui)

## NPC curandeiro parado, num canto fixo do mapa — posicao deterministica
## (nao sorteada), entao cada peer em multiplayer pode criar o dele por
## conta propria sem precisar de RPC nenhum pra' sincronizar. Cura e' um
## efeito puramente LOCAL sobre GameState.player (ver _show_heal_confirmation/
## _on_heal_confirmed), entao nao ha nada a sincronizar mesmo.
func _spawn_healer_npc() -> void:
	var npc: StaticBody2D = healer_npc_script.new()
	npc.position = _grid_to_iso(grid_size - 3, 3)
	npc.z_index = int(npc.position.y)
	npc.heal_requested.connect(_show_heal_confirmation)
	add_child(npc)

## Dialog simples de confirmacao "Quer que eu cure seus monstros? Sim/Nao" —
## Sim chama _on_heal_confirmed, Nao so' fecha (nada acontece).
func _show_heal_confirmation() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 15
	overlay.add_to_group(OVERWORLD_DIALOG_GROUP)
	add_child(overlay)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.5)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	overlay.add_child(bg)

	var panel := VBoxContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170.0
	panel.offset_top = -55.0
	panel.offset_right = 170.0
	panel.offset_bottom = 55.0
	panel.add_theme_constant_override("separation", 12)
	overlay.add_child(panel)

	var label := Label.new()
	label.text = "Quer que eu cure seus monstros?"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	panel.add_child(buttons)

	var yes_btn := Button.new()
	yes_btn.text = "Sim"
	yes_btn.pressed.connect(_on_heal_confirmed.bind(overlay))
	buttons.add_child(yes_btn)

	var no_btn := Button.new()
	no_btn.text = "Nao"
	no_btn.pressed.connect(overlay.queue_free)
	buttons.add_child(no_btn)

## Cura vida/vigor/energia de TODOS os monstros domados do jogador ate' o
## maximo — de graca, sem custo nenhum (o NPC so' pergunta uma vez por clique).
func _on_heal_confirmed(overlay: CanvasLayer) -> void:
	overlay.queue_free()
	_heal_team()

## Mesma cura do curandeiro, separada pra' o desmaio (derrota total — ver
## _faint) curar exatamente igual sem duplicar o codigo. Story 3.4: cura o
## time e o estábulo (regra pura em Stable.heal_all).
func _heal_team() -> void:
	if GameState.player == null:
		return
	Stable.heal_all(GameState.player.inventory)

## Aviso modal simples (texto + OK), mesmo padrao/layer do dialog do curandeiro
## (_show_heal_confirmation). Um aviso novo substitui o anterior em vez de empilhar.
func _show_notice(text: String) -> void:
	if is_instance_valid(_notice_overlay):
		_notice_overlay.queue_free()
	## Revisão da 3.2: o aviso não fica por cima da incubadora.
	if incubator_ui != null:
		incubator_ui.close()
	if stable_ui != null:
		stable_ui.close()
	var overlay := CanvasLayer.new()
	overlay.layer = 15
	overlay.add_to_group(OVERWORLD_DIALOG_GROUP)
	add_child(overlay)
	_notice_overlay = overlay

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.5)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	overlay.add_child(bg)

	var panel := VBoxContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170.0
	panel.offset_top = -55.0
	panel.offset_right = 170.0
	panel.offset_bottom = 55.0
	panel.add_theme_constant_override("separation", 12)
	overlay.add_child(panel)

	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)

	var ok_btn := Button.new()
	ok_btn.text = "OK"
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(overlay.queue_free)
	panel.add_child(ok_btn)

## Derrota total no solo: time curado (mesma cura do curandeiro) e avatar
## posto na celula ao lado do curandeiro (_spawn_healer_npc usa grid_size - 3;
## grid_size - 4 fica a ~36 px, dentro do INTERACT_DISTANCE do NPC).
func _faint() -> void:
	_heal_team()
	if player != null:
		player.position = IsoGrid.clamp_to_bounds(_grid_to_iso(grid_size - 4, 3))
		player.velocity = Vector2.ZERO
	_show_notice("Voce desmaiou e acordou perto do curandeiro.")

func _start_debug_combat() -> void:
	if in_combat:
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
	if GameState.player == null:
		return false
	for creature: CreatureData in GameState.player.inventory.tamed_creatures:
		if creature.is_alive():
			return true
	return false

func _on_wild_monster_bumped(monster: CharacterBody2D) -> void:
	## Com varios monstros vagando (ate' MAX_WILD_MONSTERS), mais de um podia
	## esbarrar no jogador no MESMO frame de fisica antes do primeiro conseguir
	## pausar tudo — cada esbarrao emitia player_bumped, entao o segundo
	## disparava OUTRO combate por cima do primeiro. in_combat vira true de
	## forma sincrona dentro de _enter_combat(), entao esse guard basta.
	if in_combat:
		return

	## Solo sem nenhuma criatura viva: nem comeca a luta (antes virava derrota
	## instantanea que ainda apagava o monstro). Checado ANTES de _enter_combat
	## pra' nao pausar nada que depois precisasse ser restaurado.
	if not _is_multiplayer_active() and not _has_living_tamed_creature():
		monster.start_cooldown(MONSTER_COOLDOWN_SECONDS)
		_show_notice("Seus monstros estao sem forcas. Procure o curandeiro.")
		return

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

		var player_team: Array[CreatureData] = []
		for id in BalanceConfig.current().coop_player_species:
			var ally := CreatureFactory.from_species(id)
			if ally != null:
				player_team.append(ally)
		var enemy_team: Array[CreatureData] = [monster.creature.duplicate(true)]
		combat.start_combat(player_team, enemy_team)

		rpc_start_coop_combat.rpc_id(client_id, host_id, client_id)
		return

	var player_team: Array[CreatureData] = GameState.player.inventory.tamed_creatures
	var enemy_team := EncounterBuilder.build(monster.creature.species_id, Dice.world)
	if enemy_team.is_empty():
		## Monstro sem espécie conhecida: luta contra ele mesmo, em vez de uma
		## vitória instantânea sem inimigos.
		Log.warn("content", "Encontro sem especie conhecida ('%s'); usando o proprio monstro" % monster.creature.species_id)
		enemy_team.append(monster.creature.duplicate(true))
	combat.student = _current_student()
	combat.start_combat(player_team, enemy_team)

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
	in_combat = true
	if calendar_strip != null:
		calendar_strip.visible = false
	if is_instance_valid(_week_banner):
		_week_banner.queue_free()
		_week_banner = null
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
	if incubator_ui != null:
		incubator_ui.close()
	if stable_ui != null:
		stable_ui.close()

## A luz do addon Lit e' global (nao respeita CanvasLayer — ver
## light_packer.gd), entao a tocha de QUALQUER avatar (o nosso ou, em
## multiplayer, o do outro jogador) continuaria vazando pra' tela do combate
## se nao fosse desligada explicitamente. Reaplicado em todo handler de fim
## de combate (ver _on_combat_finished/_on_client_combat_finished).
func _set_all_torches_enabled(value: bool) -> void:
	for player_node in get_tree().get_nodes_in_group("player"):
		if player_node.has_method("set_torch_enabled"):
			player_node.set_torch_enabled(value)

## wild_monster e' null pro combate de debug (essa criatura nao existe no mapa).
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
	if calendar_strip != null:
		calendar_strip.visible = true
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
		if cell == _incubator_cell() or cell == _stable_cell():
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
	var center := grid_size / 2
	occupied[Vector2i(center, center)] = true
	occupied[Vector2i(2, grid_size - 2)] = true
	## Celula do curandeiro e a do lado (onde o jogador acorda depois de
	## desmaiar, ver _faint) — sem pedra/arvore pra' ele nao nascer preso.
	occupied[Vector2i(grid_size - 3, 3)] = true
	occupied[Vector2i(grid_size - 4, 3)] = true
	## Estação da incubadora (Story 3.2).
	occupied[_incubator_cell()] = true
	## Estação do estábulo (Story 3.4).
	occupied[_stable_cell()] = true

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
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -100
	add_child(ground)

	## Ruido suave (Perlin/simplex via FastNoiseLite) em vez de alternancia
	## tipo xadrez — manchas organicas de grama mais clara/escura, parecido
	## com variacao natural de terreno em vez de um padrao mecanico repetido.
	var noise := FastNoiseLite.new()
	noise.seed = Dice.world.randi()
	noise.frequency = 0.18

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
			var shade := (noise.get_noise_2d(col, row) + 1.0) / 2.0
			tile.color = GROUND_COLOR_LOW.lerp(GROUND_COLOR_HIGH, shade)
			tile.position = _grid_to_iso(col, row)
			tile.material = LitReceiver.shared_material()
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
