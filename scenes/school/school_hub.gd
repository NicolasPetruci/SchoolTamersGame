extends Node2D
## Hub da escola (Story 4.3): o mapa da ilha-escola, sem criaturas selvagens.
## Jogo novo, load e a volta da região acabam aqui. Os 11 lugares (e o cais)
## ficam nas células da tabela PLACES; incubadoras, estábulo, loja (Story 4.9),
## salas, dormitório e o cais funcionam, e os outros 6 só avisam que ainda estão
## fechados (as histórias deles chegam depois). A cena é só o nó raiz: tudo é montado em
## código.
## Story 4.4: o hub também apresenta os beats da história (cena provisória: um
## ChoiceDialog por beat). A fila é a `pending_beats` salva no calendário: o hub
## mostra o próximo, e só ao fechar o diálogo o beat passa para visto
## (`StoryDirector.mark_seen`). Sair da cena com o diálogo aberto não perde nada.
## Story 7.3: visto o beat de uma Provação, o hub leva o aluno à região pela
## viagem de sempre; se não der, o xamã espera lá.
## Story 4.5: as aulas, a luta de treino e o evento da semana rodam no LessonFlow
## (filho do hub); enquanto ele está ocupado nada mais abre. O dormitório passa o
## tempo: Descansar gasta 1 período e Dormir vai para a manhã seguinte.
## Story 10.6: os lugares que têm um documento de lore brilham; interagir o oferece
## sem tirar o que o lugar já fazia (a regra é do LoreDocuments).
## Story 6.1: os NPCs do mapa (NpcData) ficam no hub e conversam; com a caixa
## aberta a fila, os lugares e o Caderno esperam, como em qualquer diálogo.

const Loc := preload("res://common/loc.gd")
const SchoolGroundScript := preload("res://scenes/school/school_ground.gd")
const IncubatorStationScript := preload("res://scenes/main/incubator_station.gd")
const StableStationScript := preload("res://scenes/main/stable_station.gd")
const SchoolPlaceScript := preload("res://scenes/school/school_place.gd")
const IncubatorUIScene := preload("res://scenes/incubator/incubator_ui.tscn")
const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const StableUIScene := preload("res://scenes/stable/stable_ui.tscn")
const SaveSlotsScene := preload("res://scenes/save_slots/save_slots.tscn")
const TravelTransitionScript := preload("res://scenes/common/travel_transition.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")
const ExplorationScript := preload("res://systems/exploration/exploration.gd")
const TravelRulesScript := preload("res://systems/exploration/travel_rules.gd")
const LessonFlowScript := preload("res://scenes/school/lesson_flow.gd")
const CreatureChoiceUiScript := preload("res://scenes/school/creature_choice_ui.gd")
const WarningServiceScript := preload("res://systems/calendar/warning_service.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")

const REGION_SCENE := "res://scenes/region/region.tscn"
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const BAG_UI_SCENE := preload("res://scenes/bag_ui/bag_ui.tscn")
const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")
const ShopUiScript := preload("res://scenes/shop/shop_ui.gd")
const LetterUiScript := preload("res://scenes/mail/letter_ui.gd")
const NpcTalkFlowScript := preload("res://scenes/common/npc_talk_flow.gd")
const QuestText := preload("res://scenes/common/quest_text.gd")
const TrialServiceScript := preload("res://systems/trials/trial_service.gd")
const ConfrontationFlowScript := preload("res://scenes/common/confrontation_flow.gd")
## Onde o aluno acorda depois de perder o confronto.
const HUB_SCENE := "res://scenes/school/school_hub.tscn"
const TrialScript := preload("res://resources/trial/trial_data.gd")
const SchoolLayout := preload("res://resources/school/school_layout.gd")
const MapLightScript := preload("res://scenes/common/map_light.gd")
const LoreDocuments := preload("res://systems/lore/lore_documents.gd")
const DocumentUiScript := preload("res://scenes/lore/document_ui.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")

## Grade e células dos lugares (SchoolLayout, que o validador também lê).
const GRID_SIZE := SchoolLayout.GRID_SIZE
const PLACES := SchoolLayout.PLACES
## Onde o aluno aparece em relação à porta do lugar: uma célula à frente.
const SPAWN_OFFSET := Vector2i(0, 1)

var bag_ui: CanvasLayer
## O Caderno do Aluno (Story 4.7): o menu do jogo, aberto por `open_notebook`.
var notebook_ui: NotebookUiScript
var incubator_ui: CanvasLayer
var stable_ui: CanvasLayer
var shop_ui: ShopUiScript
var player: CharacterBody2D

## Troca de cena com a transição: `func(text_key: String, scene_path: String)`.
## Vazio = a transição de verdade (TravelTransition); os testes injetam a deles.
var travel_runner := Callable()

var _overworld_ui: Node
var _save_slots: CanvasLayer
## Depois de confirmar a saída para a região: nada mais abre até a troca de cena.
var _traveling := false
## Próxima espécie do ovo e do adorno de debug (teclas G e H, Story 3.2/3.3).
var _debug_egg_index := 0
var _debug_adornment_index := 0
## O diálogo do beat que está na tela (um por vez) e o id dele.
var _beat_dialog: Node = null
var _beat_showing_id: StringName = &""
## A chegada terminou (transição saiu e, na derrota, o aviso foi fechado): só
## então os beats pendentes podem abrir, depois do aviso e não por cima dele.
var _arrival_done := false
## As aulas e o evento da semana (nó filho criado no _ready).
var _lesson_flow: LessonFlowScript
## A luz do mapa por período (Story 9.10).
var _lit_ambient: MapLightScript
## Ids das opções do dormitório, paralelos aos botões: o "Descansar" some à noite.
var _dorm_options: Array[StringName] = []
## Chave do aviso do dormitório que ainda espera para abrir (banner de semana nova,
## viagem, aula ou outro diálogo na frente). Vazio = nada esperando.
var _pending_notice_key := ""
## Pontos de atributo pendentes a abrir na chegada (uma vez, na ordem da fila).
var _pending_arrival_level_up := false
## Tela de escolha da criatura aberta (camada 12).
var _creature_choice: CreatureChoiceUiScript = null
## Carta dos pais aberta (Story 4.10, camada 12).
var _letter_ui: LetterUiScript = null
## Os lugares no mapa: id -> nó (o brilho dos documentos).
var _places: Dictionary = {}
## Documento aberto na tela (Story 10.6, camada 13).
var _document_ui: DocumentUiScript = null
## Os NPCs do mapa: conversas e missões de grau (Stories 6.1 e 6.3).
var _talk_flow: NpcTalkFlowScript
## Aviso antes de faltar que espera a vez na fila (texto vazio = nenhum) e o que fazer
## com a resposta. Vai à frente de tudo: é a resposta direta ao que o jogador acabou de pedir.
var _pending_skip_text := ""
var _pending_skip_chosen := Callable()
## Texto do "voltou comigo" que espera a vez na fila (vazio = nenhum): ocupa o lugar da
## escolha da criatura, que acabou de acontecer.
var _pending_ended_text := ""
## A Provação cujo beat acabou de ser visto e espera a vez na fila (nulo = nenhuma).
var _trial_call: TrialScript = null


## Posição em pixels da célula (mesma conta do chão iso do main.gd).
static func cell_to_iso(cell: Vector2i) -> Vector2:
	return IsoGrid.to_world(cell.x, cell.y)


## Célula onde o aluno aparece ao chegar em `id` (uma à frente da porta).
static func spawn_cell(id: StringName) -> Vector2i:
	return PLACES[id] + SPAWN_OFFSET


## Onde o aluno aparece: o load acorda no dormitório (o save só acontece lá, e
## a posição gravada pode ser do mapa antigo) e vence qualquer chegada, como no
## TravelArrival.entry_for; a volta da região, no cais; a derrota, no
## dormitório; o jogo novo, no pátio.
static func start_place(from_load: bool, arrival: StringName) -> StringName:
	if from_load:
		return &"dorm"
	if arrival == TravelArrivalScript.SCHOOL_DOCK:
		return &"dock"
	if arrival == TravelArrivalScript.SCHOOL_DORM:
		return &"dorm"
	return &"courtyard"


func _ready() -> void:
	## Sem isso o clique em CollisionObject2D (os lugares) nunca chega.
	get_viewport().physics_object_picking = true
	GameState.set_at_school(true)
	IsoGrid.bounds_size = GRID_SIZE
	_setup_lighting()
	_build_ground()
	_spawn_places()
	_spawn_npcs()
	var arrival := GameState.travel_arrival
	_place_player(SaveManager.pending_load_data != null, arrival)
	## Só agora o jogador (ou o save carregado) está registrado.
	_talk_flow.refresh()
	## O load não emite period_changed: a música e a luz saem do calendário carregado.
	MusicDirector.sync_period()
	_lit_ambient.sync()
	GameState.travel_arrival = TravelArrivalScript.NONE
	LessonService.ensure_schedule(GameState.player)
	_refresh_document_glints()
	bag_ui = BAG_UI_SCENE.instantiate()
	add_child(bag_ui)
	notebook_ui = NotebookUiScript.new()
	add_child(notebook_ui)
	## O jogador já se registrou no _ready dele (_place_player acima).
	_overworld_ui = OverworldUiScript.new()
	add_child(_overworld_ui)
	_lesson_flow = LessonFlowScript.new()
	_lesson_flow.enter_combat = _enter_combat
	_lesson_flow.exit_combat = _exit_combat
	_lesson_flow.finished.connect(_on_lesson_flow_finished)
	add_child(_lesson_flow)
	_announce_arrival(arrival)


## Mesmo padrão da faixa do calendário: conecta ao entrar na árvore, com guarda, e
## desconecta ao sair.
func _enter_tree() -> void:
	if not GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.connect(_on_game_events_beat_pending)
	## Virou o dia: o lugar que já entregou hoje volta a ter o que mostrar.
	if not GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.connect(_on_game_events_period_changed)


func _exit_tree() -> void:
	if GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.disconnect(_on_game_events_beat_pending)
	if GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.disconnect(_on_game_events_period_changed)
	IsoGrid.bounds_size = IsoGrid.GRID_SIZE
	## Quem sai do hub (para a região ou para o menu) não está mais na escola.
	GameState.set_at_school(false)


## Re-tenta a fila quando algo (diálogo, transição, outra tela) a segurava: a
## guarda não tem sinal de saída. Barato: só age com a chegada pronta, sem diálogo
## de beat e com algo na fila, sem alocar nada quando não há trabalho.
func _process(_delta: float) -> void:
	if not _arrival_done or is_instance_valid(_beat_dialog):
		return
	if _has_queue_work(GameState.player):
		_advance_queue()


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
	## Com a incubadora, o estábulo ou um diálogo aberto o Espaço é do ui_accept
	## deles, não da bolsa.
	## A bolsa antiga só alterna onde o Caderno não existe (aqui ele sempre existe).
	if event.is_action_pressed("toggle_bag") and notebook_ui == null and _can_toggle_bag():
		bag_ui.toggle()
	## Comandos de debug do dia (N), do período (P), do ovo (G) e do adorno (H):
	## só no hub (o tempo não passa explorando), sem outro menu aberto nem escolha pendente.
	if BuildFlags.debug_tools and GameState.player != null and not _traveling and not _flow_busy() \
			and not _must_choose_creature() \
			and get_tree().get_first_node_in_group(&"blocks_player_movement") == null \
			and not OverworldUiScript.dialog_open(get_tree()):
		if event.is_action_pressed("debug_day_next"):
			var day := DayDriver.next_day(GameState.player)
			Log.info("calendar", "Debug: manhã do dia %d" % day)
		elif event.is_action_pressed("debug_period_next"):
			Calendar.advance_period(GameState.player)
		elif event.is_action_pressed("debug_give_egg"):
			var egg := DayDriver.give_egg(GameState.player, _debug_egg_index)
			_debug_egg_index += 1
			if egg != null:
				Log.info("eggs", "Ovo de debug: %s" % egg.species_id)
		elif event.is_action_pressed("debug_give_adornment"):
			var adornment := DayDriver.give_adornment(GameState.player, _debug_adornment_index)
			_debug_adornment_index += 1
			if adornment != null:
				Log.info("eggs", "Adorno de debug: %s" % adornment.id)


# --- Lugares ---

func _spawn_places() -> void:
	incubator_ui = IncubatorUIScene.instantiate()
	add_child(incubator_ui)
	incubator_ui.before_hatching = _birth_scene
	incubator_ui.after_hatching = _birth_welcome
	stable_ui = StableUIScene.instantiate()
	add_child(stable_ui)
	shop_ui = ShopUiScript.new()
	add_child(shop_ui)
	for id: StringName in PLACES:
		var place: StaticBody2D
		match id:
			&"incubators":
				place = IncubatorStationScript.new()
			&"stable":
				place = StableStationScript.new()
			_:
				place = SchoolPlaceScript.new()
				place.place_id = id
		place.position = cell_to_iso(PLACES[id])
		place.z_index = int(place.position.y)
		place.can_open = _can_open_place
		place.open_requested.connect(_on_place_open_requested.bind(id))
		add_child(place)
		_places[id] = place


# --- Documentos de lore (Story 10.6) ---

func place_node(id: StringName) -> Node2D:
	return _places.get(id)


func document_ui() -> DocumentUiScript:
	return _document_ui


func _refresh_document_glints() -> void:
	for id: StringName in _places:
		var place: Node2D = _places[id]
		if place.has_method("set_glint"):
			place.set_glint(LoreDocuments.pending_at(GameState.player, id) != null)


func _on_game_events_period_changed(_day: int, _period: int) -> void:
	## No fim do quadro: quem avança o dia ainda está mexendo no calendário.
	_refresh_document_glints.call_deferred()


## Pega o documento e já o mostra para ler.
func _collect_document(id: StringName) -> void:
	if not LoreDocuments.collect(GameState.player, id):
		return
	_refresh_document_glints()
	_document_ui = DocumentUiScript.new()
	add_child(_document_ui)
	_document_ui.closed.connect(_on_document_closed.bind(_document_ui))
	_document_ui.open_document(ContentDB.lore_document(id))


func _on_document_closed(screen: DocumentUiScript) -> void:
	if _document_ui == screen:
		_document_ui = null
	screen.queue_free()
	_advance_queue.call_deferred()


## Lugar ainda fechado com um documento do lado de fora: o aviso de sempre, a
## frase do achado e a escolha de ler. "Agora não" deixa tudo como está.
func _offer_document(place_id: StringName, doc: DocumentScript) -> void:
	var place_name := tr(SchoolPlaceScript.name_key(place_id))
	var text := "%s\n\n%s" % [tr("SCHOOL.PLACE_CLOSED").format({"place": place_name}), tr(doc.offer_key)]
	_open_choice(text, [tr(doc.action_key), tr("DOCS.LATER")], _on_document_offer_chosen.bind(doc.id))


func _on_document_offer_chosen(index: int, id: StringName) -> void:
	if index == 0:
		_collect_document(id)


# --- NPCs (Stories 6.1 e 6.3) ---

func _spawn_npcs() -> void:
	_talk_flow = NpcTalkFlowScript.new()
	_talk_flow.enter_combat = _enter_combat
	_talk_flow.exit_combat = _exit_combat
	_talk_flow.finished.connect(_on_lesson_flow_finished)
	add_child(_talk_flow)
	_talk_flow.setup(self, NpcData.MAP_SCHOOL, _can_open_place)


## Conversa ou missão de grau (NpcTalkFlow).
func _on_npc_talk_requested(id: StringName) -> void:
	_talk_flow.talk(id)


## Uma aula (ou o evento) ou uma conversa com NPC em andamento.
func _flow_busy() -> bool:
	return _lesson_flow.is_busy() or _talk_flow.is_busy()


## Uma das telas das estações (incubadora, estábulo ou loja) está aberta.
func _station_ui_open() -> bool:
	if is_instance_valid(_document_ui) and _document_ui.is_open():
		return true
	return (incubator_ui != null and incubator_ui.is_open()) or (stable_ui != null and stable_ui.is_open()) \
			or (shop_ui != null and shop_ui.is_open())


func _save_slots_open() -> bool:
	return is_instance_valid(_save_slots) and not _save_slots.is_queued_for_deletion()


## A punição acabou e falta escolher a criatura que volta: bloqueia lugares, bolsa e debug.
func _must_choose_creature() -> bool:
	return GameState.player != null and WarningServiceScript.must_choose_creature(GameState.player.calendar)


## Os lugares só abrem sem outro menu do mapa (bolsa, estações, diálogo, tela de
## slots), sem escolha de criatura pendente e antes de a viagem começar (revisão da 3.2).
func _can_open_place() -> bool:
	if _traveling or GameState.player == null or _flow_busy() or _must_choose_creature():
		return false
	if _station_ui_open() or _save_slots_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	if notebook_ui != null and notebook_ui.is_open():
		return false
	return not OverworldUiScript.dialog_open(get_tree())


## A bolsa só alterna com o mapa livre: sem viagem, estação, slots, diálogo,
## escolha pendente, transição de chegada ou outra tela que segure o avatar.
func _can_toggle_bag() -> bool:
	return not _traveling and not _flow_busy() and not _must_choose_creature() \
			and not _station_ui_open() and not _save_slots_open() \
			and OverworldUiScript.bag_toggle_allowed(get_tree())


## O Caderno é o menu principal: abre só com o mapa livre, sem bolsa, estação, slots,
## escolha de criatura pendente, aula, viagem nem banner de semana na tela.
func _can_open_notebook() -> bool:
	if notebook_ui == null or notebook_ui.is_open() or GameState.player == null:
		return false
	if _traveling or _flow_busy() or _must_choose_creature():
		return false
	## Aviso, beat ou evento esperando na fila (inclusive o que reabre no fim do quadro): a
	## fila abre primeiro, no próximo `_process`, e o Caderno não passa na frente.
	if is_instance_valid(_beat_dialog) or _has_queue_work(GameState.player):
		return false
	if _station_ui_open() or _save_slots_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	if is_instance_valid(_overworld_ui) and _overworld_ui.has_banner():
		return false
	return OverworldUiScript.notebook_allowed(get_tree())


func _on_place_open_requested(id: StringName) -> void:
	if not _can_open_place():
		return
	var doc := LoreDocuments.pending_at(GameState.player, id)
	match id:
		&"incubators":
			incubator_ui.open(GameState.player)
		&"stable":
			stable_ui.open(GameState.player)
		&"shop":
			if doc == null:
				shop_ui.set_extra("")
			else:
				shop_ui.set_extra(tr(doc.action_key), _collect_document.bind(doc.id))
			shop_ui.open_for(GameState.player)
		&"classrooms":
			if doc == null:
				_lesson_flow.open_classrooms()
			else:
				_lesson_flow.open_classrooms(tr(doc.action_key), _collect_document.bind(doc.id))
		&"dorm":
			_open_dorm()
		&"dock":
			## Região fechada (Story 5.7): diz o motivo direto, sem convidar a sair.
			var region := ContentDB.region(ExplorationScript.DESTINATION)
			if TravelRulesScript.destination_error(region, GameState.player.calendar) != "":
				_show_dock_error(TravelRulesScript.ERR_REGION_CLOSED)
				return
			_open_choice(tr("TRAVEL.LEAVE_PROMPT"), [tr("COMMON.YES"), tr("COMMON.NO")], _on_dock_dialog_chosen)
		_:
			if doc != null:
				_offer_document(id, doc)
			else:
				_open_closed_notice(id)


## Lugar sem conteúdo ainda: aviso curto na voz do caderno.
func _open_closed_notice(id: StringName) -> void:
	var place_name := tr(SchoolPlaceScript.name_key(id))
	_open_choice(tr("SCHOOL.PLACE_CLOSED").format({"place": place_name}), [tr("COMMON.OK")])


## Dormitório (FR39): o único lugar que cura tudo e salva. As opções são
## despachadas por id (`_dorm_options`), não por índice: à noite "Descansar" some,
## porque seria o mesmo que "Dormir".
func _open_dorm() -> void:
	_dorm_options = []
	var labels: Array[String] = []
	if GameState.player.calendar.period != CalendarState.Period.NOITE:
		_dorm_options.append(&"rest")
		labels.append(tr("DORM.REST"))
	_dorm_options.append(&"sleep")
	labels.append(tr("DORM.SLEEP"))
	_dorm_options.append(&"save")
	labels.append(tr("DORM.SAVE"))
	_dorm_options.append(&"cancel")
	labels.append(tr("COMMON.CANCEL"))
	_open_choice(tr("DORM.TITLE"), labels, _on_dorm_dialog_chosen)


func _on_dorm_dialog_chosen(index: int) -> void:
	if index < 0 or index >= _dorm_options.size():
		return
	var calendar := GameState.player.calendar
	match _dorm_options[index]:
		&"rest":
			var at_risk := LessonService.lessons_at_risk(calendar, 1)
			if at_risk.is_empty():
				_do_dorm_rest()
			else:
				_request_skip_warning(calendar, at_risk, _on_rest_skip_confirmed)
		&"sleep":
			var steps := CalendarRules.PERIOD_COUNT - calendar.period
			var at_risk := LessonService.lessons_at_risk(calendar, steps)
			if at_risk.is_empty():
				_do_dorm_sleep()
			else:
				_request_skip_warning(calendar, at_risk, _on_sleep_skip_confirmed)
		&"save":
			_save_slots = SaveSlotsScene.instantiate()
			add_child(_save_slots)
			_save_slots.open_for_save(_dorm_position)


## Descansar cura o time, o estábulo e o aluno, e gasta 1 período.
func _do_dorm_rest() -> void:
	var was_punished := WarningServiceScript.is_punished(GameState.player.calendar)
	_restore_everyone()
	Calendar.advance_period(GameState.player)
	_open_dorm_notice_unless_detention_started("DORM.RESTED", was_punished)


func _do_dorm_sleep() -> void:
	var was_punished := WarningServiceScript.is_punished(GameState.player.calendar)
	_restore_everyone()
	Calendar.advance_to_next_day(GameState.player)
	_open_dorm_notice_unless_detention_started("DORM.SLEPT", was_punished)


func _on_rest_skip_confirmed(index: int, expected_day: int, expected_period: int) -> void:
	if _can_confirm_skip(index, expected_day, expected_period):
		_do_dorm_rest()


func _on_sleep_skip_confirmed(index: int, expected_day: int, expected_period: int) -> void:
	if _can_confirm_skip(index, expected_day, expected_period):
		_do_dorm_sleep()


func _restore_everyone() -> void:
	Stable.heal_all(GameState.player.inventory)
	StudentProgression.restore(GameState.player.student)


## Se a décima advertência veio do tempo que passou, o anúncio da punição já explica
## o dia: "Todos estão recuperados" logo antes do confisco soaria errado.
func _open_dorm_notice_unless_detention_started(key: String, was_punished: bool) -> void:
	if not was_punished and WarningServiceScript.is_punished(GameState.player.calendar):
		_advance_queue.call_deferred()
		return
	_open_dorm_notice(key)


## O aviso do dormitório espera quem estiver na frente (banner de semana nova,
## viagem, aula, outro diálogo) em vez de sumir: a chave fica guardada e o
## `_process` tenta de novo.
func _open_dorm_notice(key: String) -> void:
	_pending_notice_key = key
	_advance_queue()


func _show_pending_notice() -> void:
	if _pending_notice_key == "" or _overlay_blocked():
		return
	var key := _pending_notice_key
	_pending_notice_key = ""
	_open_choice(tr(key), [tr("COMMON.OK")], _on_queue_dialog_chosen)


## Posição gravada no save: o aluno acorda no dormitório ao carregar.
func _dorm_position() -> Vector2:
	return cell_to_iso(spawn_cell(&"dorm"))


func _on_dock_dialog_chosen(index: int) -> void:
	if index != 0:
		return
	## Confere antes sem efeito: se a saída seria recusada, não pergunta sobre falta.
	var error := ExplorationScript.leave_error(GameState.player)
	if error != "":
		_show_dock_error(error)
		return
	var calendar := GameState.player.calendar
	var at_risk := LessonService.lessons_at_risk(calendar, TravelRulesScript.return_steps(calendar))
	if at_risk.is_empty():
		_do_dock_leave()
	else:
		_request_skip_warning(calendar, at_risk, _on_dock_skip_confirmed)


func _on_dock_skip_confirmed(index: int, expected_day: int, expected_period: int) -> void:
	if _can_confirm_skip(index, expected_day, expected_period):
		_do_dock_leave()


func _do_dock_leave() -> void:
	var result := ExplorationScript.leave(GameState.player)
	if not result["ok"]:
		_show_dock_error(result["error"])
		return
	## A saída não mexe no relógio: a exploração acontece no período atual.
	_traveling = true
	GameState.travel_arrival = TravelArrivalScript.REGION
	_go_to_scene("TRAVEL.DEPARTING", REGION_SCENE)


func _show_dock_error(error: String) -> void:
	match error:
		TravelRulesScript.ERR_REGION_CLOSED:
			var region := ContentDB.region(ExplorationScript.DESTINATION)
			_open_choice(tr("TRAVEL.REGION_CLOSED").format({"region": tr(region.name_key)}), [tr("COMMON.OK")])
		TravelRulesScript.ERR_ALREADY_EXPLORED:
			_open_choice(tr("TRAVEL.ALREADY_EXPLORED"), [tr("COMMON.OK")])
		TravelRulesScript.ERR_TEAM_EXHAUSTED:
			_open_choice(tr("TRAVEL.TEAM_EXHAUSTED"), [tr("COMMON.OK")])
		TravelRulesScript.ERR_DETAINED:
			_open_detained_notice()


## Aviso antes de faltar (Story 4.6, UX-DR21): entra na fila do hub e abre só com o
## caminho livre (sem banner, beat, evento ou outro diálogo na frente), um quadro
## depois porque o diálogo anterior ainda está saindo da árvore dentro do `chosen`.
## "Voltar" tem o foco. Sem texto a mostrar (custo 0 e nenhuma aula obrigatória), a
## ação segue direto, sem diálogo.
func _request_skip_warning(calendar: CalendarState, at_risk: Array[ScheduledLesson], on_confirmed: Callable) -> void:
	var text := LessonFlowScript.skip_warning_text(calendar, at_risk)
	var on_chosen := on_confirmed.bind(calendar.day, calendar.period)
	if text == "":
		on_chosen.call(1)
		return
	_pending_skip_text = text
	_pending_skip_chosen = on_chosen
	_advance_queue.call_deferred()


func _show_pending_skip_warning() -> void:
	var text := _pending_skip_text
	var on_chosen := _pending_skip_chosen
	_pending_skip_text = ""
	_pending_skip_chosen = Callable()
	## A escolha da criatura pode ter virado pendente enquanto o aviso esperava.
	if _traveling or _must_choose_creature():
		return
	_open_choice(text, [tr("WARNING.BACK"), tr("WARNING.SKIP_ANYWAY")], on_chosen)


## Revalida o estado ao confirmar a falta: o período pode ter mudado enquanto o aviso
## estava aberto, e índice 0 ("Voltar") ou -1 (cancelar) não fazem nada.
func _can_confirm_skip(index: int, expected_day: int, expected_period: int) -> bool:
	if index != 1 or GameState.player == null or GameState.player.calendar == null:
		return false
	if _traveling or _flow_busy() or _must_choose_creature():
		return false
	return GameState.player.calendar.day == expected_day and GameState.player.calendar.period == expected_period


## Cais fechado pela punição (Story 4.6): com a criatura por buscar, o aviso pede a
## criatura; em punição, diz quantos dias faltam (o dia do mês seria ambíguo na
## virada do mês).
func _open_detained_notice() -> void:
	var calendar := GameState.player.calendar
	if WarningServiceScript.must_choose_creature(calendar):
		_open_choice(tr("TRAVEL.DETAINED_CHOICE"), [tr("COMMON.OK")])
		return
	var days_left := WarningServiceScript.detention_days_left(calendar)
	if days_left <= 1:
		_open_choice(tr("TRAVEL.DETAINED_LAST"), [tr("COMMON.OK")])
		return
	_open_choice(tr("TRAVEL.DETAINED").format({"n": days_left}), [tr("COMMON.OK")])


## Troca de cena pela transição, ou pelo `travel_runner` injetado (testes).
func _go_to_scene(text_key: String, scene_path: String) -> void:
	if travel_runner.is_valid():
		travel_runner.call(text_key, scene_path)
	else:
		TravelTransitionScript.go(get_tree(), text_key, scene_path)


## Abre um ChoiceDialog; `on_chosen` recebe o índice (-1 = cancelado).
func _open_choice(text: String, options: Array[String], on_chosen: Callable = Callable()) -> void:
	OverworldUiScript.open_choice(self, text, options, on_chosen)


# --- Chegada ---

func _place_player(from_load: bool, arrival: StringName) -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	## Depois do add_child: no load o player.gd põe a posição do save (do mapa antigo).
	player.position = cell_to_iso(spawn_cell(start_place(from_load, arrival)))


## A ordem da chegada: transição sai -> aviso de derrota (só no dormitório) ->
## beats pendentes. O aviso espera a transição sair, senão abriria por baixo do
## papel.
func _announce_arrival(arrival: StringName) -> void:
	var transition := get_tree().get_first_node_in_group(TravelTransitionScript.GROUP)
	if transition != null:
		transition.tree_exited.connect(_on_arrival_transition_tree_exited.bind(arrival), CONNECT_ONE_SHOT)
	else:
		_on_arrival_transition_tree_exited(arrival)


## A derrota na região acorda o aluno no dormitório e avisa que o dia foi
## perdido; os beats pendentes só abrem depois do aviso. Nas outras chegadas a
## cadeia termina aqui.
func _on_arrival_transition_tree_exited(arrival: StringName) -> void:
	if arrival == TravelArrivalScript.SCHOOL_DORM:
		_open_choice(tr("TRAVEL.FAINTED"), [tr("COMMON.OK")], _on_fainted_dialog_chosen)
	else:
		_finish_arrival()


func _on_fainted_dialog_chosen(_index: int) -> void:
	_finish_arrival()


## Fim da cadeia de chegada: entra na fila única (aviso do dormitório -> punição ->
## advertências novas -> escolha da criatura -> pontos de atributo -> mesada ->
## cartas -> região que vai fechar -> beat -> evento).
func _finish_arrival() -> void:
	_arrival_done = true
	_pending_arrival_level_up = true
	_advance_queue()


# --- Fila de avisos, advertências, beats e evento ---

func _needs_detention_announcement(calendar: CalendarState) -> bool:
	return calendar != null and calendar.detention_until > 0 and not calendar.detention_announced


## Checagem barata para o `_process` (sem alocar quando não há nada pendente).
func _has_queue_work(data: PlayerData) -> bool:
	if _pending_notice_key != "" or _pending_arrival_level_up or _pending_skip_text != "" or _pending_ended_text != "" \
			or _trial_call != null:
		return true
	if data == null or data.calendar == null:
		return false
	if _has_allowance_notice(data) or ParentsMail.next_unread(data) != null or Quests.next_notice(data) != null:
		return true
	var calendar := data.calendar
	if _has_region_warning(calendar):
		return true
	if _needs_detention_announcement(calendar) or calendar.warnings > calendar.warnings_seen:
		return true
	if WarningServiceScript.must_choose_creature(calendar):
		return true
	return not calendar.pending_beats.is_empty() or LessonService.current_event(calendar) != null


## Há algum aviso de prioridade maior que beat e evento esperando na fila.
func _has_priority_notice(data: PlayerData) -> bool:
	if _pending_notice_key != "" or _pending_arrival_level_up or _pending_skip_text != "" or _pending_ended_text != "":
		return true
	if data == null or data.calendar == null:
		return false
	var calendar := data.calendar
	return _needs_detention_announcement(calendar) or calendar.warnings > calendar.warnings_seen \
			or WarningServiceScript.must_choose_creature(calendar) or _has_allowance_notice(data) \
			or ParentsMail.next_unread(data) != null or _has_region_warning(calendar) or Quests.next_notice(data) != null


## Aviso de região perto de fechar ainda não visto (Story 5.7).
func _has_region_warning(calendar: CalendarState) -> bool:
	return RegionScheduleScript.pending_warning(ContentDB.regions(), calendar) != null


## Mesada creditada e ainda não anunciada (Story 4.9).
func _has_allowance_notice(data: PlayerData) -> bool:
	return data.economy != null and data.economy.allowance_notice > 0


## Ponto único da fila do hub (Story 4.6): um diálogo/tela por vez, sempre com
## `_overlay_blocked`. Ordem: aviso antes de faltar -> dormitório -> punição começou ->
## advertências novas -> escolha da criatura (ou o "voltou comigo" que vem dela) ->
## pontos de atributo (só na chegada) -> mesada -> cartas dos pais -> região que vai
## fechar -> avisos de missão -> beat -> ida à Provação -> evento.
func _advance_queue() -> void:
	if is_instance_valid(_beat_dialog) or _overlay_blocked():
		return
	if _pending_skip_text != "":
		_show_pending_skip_warning()
		return
	if _pending_notice_key != "":
		_show_pending_notice()
		return
	var data := GameState.player
	if data == null or data.calendar == null:
		_pending_arrival_level_up = false
		return
	var calendar := data.calendar
	if _needs_detention_announcement(calendar):
		_show_detention_started(calendar)
		return
	if calendar.warnings > calendar.warnings_seen:
		_show_new_warnings(calendar)
		return
	if _pending_ended_text != "":
		_show_detention_ended_notice()
		return
	if WarningServiceScript.must_choose_creature(calendar):
		if _show_creature_choice(data):
			return
	if _pending_arrival_level_up:
		_pending_arrival_level_up = false
		if _lesson_flow.open_level_up():
			return
	if _has_allowance_notice(data):
		_show_allowance_notice(data)
		return
	var letter := ParentsMail.next_unread(data)
	if letter != null:
		_show_letter(letter)
		return
	if _has_region_warning(calendar):
		_show_region_warning(calendar)
		return
	var quest := Quests.next_notice(data)
	if quest != null:
		_open_choice(QuestText.notice(quest, data), [tr("COMMON.OK")], _on_quest_notice_chosen.bind(quest.id))
		return
	if not calendar.pending_beats.is_empty():
		_show_next_beat()
		return
	if _trial_call != null:
		_answer_trial_call()
		return
	if LessonService.current_event(calendar) != null:
		_show_next_event()


## Falha, conclusão ou expiração que aconteceu longe (Story 6.4): sai da fila ao
## fechar.
func _on_quest_notice_chosen(_index: int, id: StringName) -> void:
	Quests.clear_notice(id)
	_advance_queue.call_deferred()


func _show_detention_started(calendar: CalendarState) -> void:
	var limit := BalanceConfig.current().warnings_limit
	## Ao anunciar, a punição ainda pode não ter começado (hoje é a décima): o mínimo é 1.
	var days := maxi(WarningServiceScript.detention_days_left(calendar), 1)
	var text := "%s\n\n%s" % [
		tr("DETENTION.STARTED").format({"limit": limit}),
		tr("DETENTION.STARTED_RULES").format({"n": days}),
	]
	_open_choice(text, [tr("COMMON.OK")], _on_detention_started_dialog_chosen)


func _on_detention_started_dialog_chosen(_index: int) -> void:
	if GameState.player != null and GameState.player.calendar != null:
		GameState.player.calendar.detention_announced = true
		GameState.player.calendar.warnings_seen = GameState.player.calendar.warnings
	_advance_queue.call_deferred()


func _show_new_warnings(calendar: CalendarState) -> void:
	var added := calendar.warnings - calendar.warnings_seen
	var limit := BalanceConfig.current().warnings_limit
	var key := "WARNING.NEW_ONE" if added == 1 else "WARNING.NEW_MANY"
	var text := tr(key).format({"n": added, "total": calendar.warnings, "limit": limit})
	_open_choice(text, [tr("COMMON.OK")], _on_warnings_dialog_chosen)


func _on_warnings_dialog_chosen(_index: int) -> void:
	if GameState.player != null and GameState.player.calendar != null:
		GameState.player.calendar.warnings_seen = GameState.player.calendar.warnings
	_advance_queue.call_deferred()


func _show_allowance_notice(data: PlayerData) -> void:
	var text := tr("ECONOMY.ALLOWANCE").format({"n": data.economy.allowance_notice})
	_open_choice(text, [tr("COMMON.OK")], _on_allowance_dialog_chosen)


## Visto (OK ou cancelar): não avisa de novo.
func _on_allowance_dialog_chosen(_index: int) -> void:
	if GameState.player != null and GameState.player.economy != null:
		GameState.player.economy.allowance_notice = 0
	_advance_queue.call_deferred()


## A carta não lida mais antiga (Story 4.10). Uma por vez: ao fechar, a fila traz a
## próxima.
func _show_letter(letter: LetterState) -> void:
	if is_instance_valid(_letter_ui) and _letter_ui.is_open():
		return
	_letter_ui = LetterUiScript.new()
	add_child(_letter_ui)
	_letter_ui.closed.connect(_on_letter_closed.bind(_letter_ui))
	_letter_ui.open_for(letter)


func _on_letter_closed(screen: LetterUiScript) -> void:
	_letter_ui = null
	screen.queue_free()
	## A tela ainda está saindo da árvore dentro do `closed`.
	_advance_queue.call_deferred()


## Aviso de que a região vai fechar (Story 5.7). O nível vai preso ao diálogo: é
## ele que o jogador viu, e só conta como visto quando o diálogo fecha.
func _show_region_warning(calendar: CalendarState) -> void:
	var region := RegionScheduleScript.pending_warning(ContentDB.regions(), calendar)
	var days := RegionScheduleScript.days_left(region, calendar.day)
	var key := "REGION_CLOSE.WARNING_ONE" if days == 1 else "REGION_CLOSE.WARNING_MANY"
	var text := tr(key).format({"region": tr(region.name_key), "n": days})
	var level := RegionScheduleScript.warning_due(region, calendar.day)
	_open_choice(text, [tr("COMMON.OK")], _on_region_warning_chosen.bind(region.id, level))


func _on_region_warning_chosen(_index: int, region_id: StringName, level: int) -> void:
	if GameState.player != null:
		RegionScheduleScript.mark_warned(GameState.player.calendar, region_id, level)
	_advance_queue.call_deferred()


## Abre a escolha da criatura (ou encerra sem tela se a lista de confiscadas estiver
## vazia). Devolve true se abriu a tela e a fila deve esperar.
func _show_creature_choice(data: PlayerData) -> bool:
	if data.inventory == null or data.inventory.seized_creatures.is_empty():
		WarningServiceScript.finish_without_choice(data)
		return false
	if is_instance_valid(_creature_choice) and _creature_choice.is_open():
		return true
	_creature_choice = CreatureChoiceUiScript.new()
	add_child(_creature_choice)
	_creature_choice.chosen.connect(_on_creature_choice_chosen)
	_creature_choice.open(data.inventory.seized_creatures)
	return true


func _on_creature_choice_chosen(creature: CreatureData) -> void:
	_creature_choice = null
	## Recusada (a criatura não está entre as confiscadas): nada voltou, então não há o
	## que anunciar; a fila segue e reabre a escolha se ela ainda estiver pendente.
	if WarningServiceScript.choose_creature(GameState.player, creature):
		_pending_ended_text = tr("DETENTION.ENDED").format({"name": Loc.t(creature.creature_name)})
	## A tela de escolha ainda está saindo da árvore dentro do `chosen`.
	_advance_queue.call_deferred()


func _show_detention_ended_notice() -> void:
	var text := _pending_ended_text
	_pending_ended_text = ""
	_open_choice(text, [tr("COMMON.OK")], _on_queue_dialog_chosen)


func _on_queue_dialog_chosen(_index: int) -> void:
	_advance_queue.call_deferred()


func _on_lesson_flow_finished() -> void:
	_advance_queue.call_deferred()


## Um beat entrou na fila. Abre no fim do quadro, e não aqui: o sinal vem de dentro
## da emissão do period_changed, e o diálogo abriria antes dos outros ouvintes dele.
func _on_game_events_beat_pending(_beat_id: StringName) -> void:
	_advance_queue.call_deferred()


## Abre o próximo beat pendente, se nada está no caminho (nem aviso prioritário na
## fila). O `_process` tenta de novo. O beat só sai da fila quando o diálogo fecha.
func _show_next_beat() -> void:
	if is_instance_valid(_beat_dialog) or _overlay_blocked() or _has_priority_notice(GameState.player):
		return
	var beat := StoryDirector.next_pending(GameState.player)
	if beat == null:
		return
	## Story 10.5: o confronto final tem cenas, luta e fecho próprios.
	if beat.id == Confrontation.BEAT:
		_open_confrontation()
		return
	var text := "%s\n\n%s" % [tr(beat.title_key), tr(beat.text_key)]
	_beat_showing_id = beat.id
	if beat.cutscene_id != &"":
		## Story 10.1: a cena vale o mesmo que o aviso (ver ou pular marca o beat).
		var scene := CutscenePlayer.start(self, beat.cutscene_id, _cutscene_context())
		if scene != null:
			scene.finished.connect(func(_skipped: bool) -> void:
				_apply_scene_effects(beat.cutscene_id, scene.decisions)
				_on_beat_dialog_chosen(0))
			scene.aborted.connect(func() -> void:
				_beat_showing_id = &""
				_beat_dialog = null)
			_beat_dialog = scene
			return
	_beat_dialog = OverworldUiScript.open_choice(self, text, [tr("STORY.CONTINUE")], _on_beat_dialog_chosen)


## Story 10.5: o fluxo do confronto ocupa o lugar do diálogo do beat até acabar.
func _open_confrontation() -> void:
	var flow := ConfrontationFlowScript.new()
	add_child(flow)
	flow.setup(self, _enter_combat, _exit_combat, _cutscene_context)
	flow.finished.connect(func() -> void:
		_beat_dialog = null
		flow.queue_free()
		_advance_queue.call_deferred())
	flow.lost.connect(_on_confrontation_lost)
	_beat_dialog = flow
	flow.open()


## Perder ou fugir é a derrota normal (FR40): o aluno acorda no dormitório na
## manhã seguinte.
func _on_confrontation_lost() -> void:
	_traveling = true
	## A semana nova que o desmaio abre é anunciada na chegada, não aqui.
	_overworld_ui.defer_banners = true
	ExplorationScript.faint(GameState.player)
	GameState.travel_arrival = TravelArrivalScript.SCHOOL_DORM
	_go_to_scene("TRAVEL.WAKING", HUB_SCENE)


## Algo no caminho de um diálogo novo: a chegada em andamento, a viagem, outro
## diálogo, uma transição, outra tela que segure o avatar, uma aula rolando ou o
## banner de semana nova (o diálogo abriria por baixo dele, já aceitando Enter e Esc).
func _overlay_blocked() -> bool:
	return not _arrival_done or _traveling or _flow_busy() \
			or (is_instance_valid(_overworld_ui) and _overworld_ui.has_banner()) \
			or OverworldUiScript.dialog_open(get_tree()) \
			or get_tree().get_first_node_in_group(&"blocks_player_movement") != null \
			or get_tree().get_first_node_in_group(TravelTransitionScript.GROUP) != null


## Abre o evento da semana quando o período dele chegou, sem aviso prioritário nem
## beat pendente e com as mesmas guardas do beat. Só marca como respondido ao responder.
func _show_next_event() -> void:
	var data := GameState.player
	if data == null or data.calendar == null or _has_priority_notice(data) or not data.calendar.pending_beats.is_empty():
		return
	var event := LessonService.current_event(data.calendar)
	if event == null or is_instance_valid(_beat_dialog) or _overlay_blocked():
		return
	_lesson_flow.start_event(event)


## O jogador fechou o diálogo (Continuar ou cancelar): o beat foi visto. O diálogo
## ainda está saindo da árvore, então o próximo item da fila abre no fim do quadro.
func _cutscene_context() -> Dictionary:
	var data := GameState.player
	var context := {"student": data.student if data != null else null, "flags": _story_flags(data)}
	## Story 10.4: depois do arrombamento as cenas sabem que ovo sumiu.
	if EggTheft.happened(data):
		context["especie"] = EggTheft.species_name(data)
		context["tint"] = _shell_color(data.hatchery.theft_species)
	return context


## A situação do jogador, para as falas que mudam (Story 10.2).
static func _story_flags(data: PlayerData) -> Array[StringName]:
	var flags: Array[StringName] = []
	if data == null or data.calendar == null:
		return flags
	if Confrontation.is_retry(data):
		flags.append(&"confronto_repetido")
	if AreaMap.is_revealed(data, ExplorationScript.DESTINATION) \
			or (data.inventory != null and data.inventory.count_of(ContentDB.item(&"mapa_vila_allegria")) > 0):
		flags.append(&"tem_mapa")
	if data.calendar.last_exploration_day > 0:
		flags.append(&"ja_saiu")
	if EggTheft.happened(data):
		flags.append(&"ovo_proprio" if data.hatchery.theft == EggTheft.OWN else &"ovo_agatha")
	var entry := Quests.entry_of(StoryRules.SECOND_EGG_QUEST, data)
	if entry != null and entry.state == QuestState.State.ACTIVE:
		var quest := ContentDB.quest(StoryRules.SECOND_EGG_QUEST)
		flags.append(&"agatha_pronta" if QuestRules.is_ready(quest, entry) else &"agatha_ativa")
	else:
		flags.append(&"agatha_ouvida" if entry != null and entry.heard > 0 else &"agatha_nova")
	return flags


## O que uma cena de beat muda no jogo, uma vez só, no fim (vista ou pulada).
func _apply_scene_effects(scene_id: StringName, decisions: Array[StringName]) -> void:
	if scene_id != &"pedido_agatha":
		return
	## A oferta foi ouvida (entra no Caderno); aceitar é o mesmo da conversa.
	Quests.mark_heard(StoryRules.SECOND_EGG_QUEST)
	if decisions.has(&"aceitar"):
		Quests.accept(StoryRules.SECOND_EGG_QUEST)
	if _talk_flow != null:
		_talk_flow.refresh()


## Beat 5: o primeiro nascimento na incubadora ganha a cena antes da rachadura.
func _birth_scene(egg: EggState, resume: Callable) -> bool:
	if not StoryRules.birth_scene_due(GameState.player):
		return false
	var context := _cutscene_context()
	context["tint"] = _shell_color(egg.species_id)
	var scene := CutscenePlayer.start(self, &"nascimento", context)
	if scene == null:
		return false
	scene.finished.connect(func(_skipped: bool) -> void: resume.call())
	scene.aborted.connect(incubator_ui.close)
	return true


## Depois do nome, as boas-vindas.
func _birth_welcome(egg: EggState, creature: CreatureData) -> void:
	if not StoryRules.birth_scene_due(GameState.player):
		return
	var context := _cutscene_context()
	context["tint"] = _shell_color(egg.species_id)
	context["criatura"] = creature.creature_name
	## Conta já no nome: o ovo se foi e as duas partes não repetem, mesmo que as
	## boas-vindas sejam interrompidas.
	StoryDirector.mark_scene_seen(GameState.player, StoryRules.BIRTH)
	CutscenePlayer.start(self, &"nascimento_boas_vindas", context)


## A cor da casca da espécie: a média do miolo do desenho do ovo (sem o contorno).
static func _shell_color(species_id: StringName) -> Color:
	var image := ItemIcon.egg(species_id).get_image()
	var sum := Vector3.ZERO
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.5 and pixel.v > 0.3:
				sum += Vector3(pixel.r, pixel.g, pixel.b)
				count += 1
	if count == 0:
		return Color.WHITE
	sum /= count
	return Color(sum.x, sum.y, sum.z)


func _on_beat_dialog_chosen(_index: int) -> void:
	StoryDirector.mark_seen(GameState.player, _beat_showing_id)
	var called := TrialServiceScript.opened_by(_beat_showing_id)
	if called != null:
		_trial_call = called
	_beat_showing_id = &""
	_beat_dialog = null
	_advance_queue.call_deferred()


## A primeira tentativa (Story 7.3): o aluno viaja pela viagem normal, sem
## pergunta. À noite, com aula que se perderia na ida ou sem poder viajar (time,
## punição, já explorou hoje), não vai: o xamã espera na vila e a oferta abre
## quando o aluno chegar, para ninguém levar falta por causa do beat.
func _answer_trial_call() -> void:
	var trial := _trial_call
	_trial_call = null
	var data := GameState.player
	if not TrialServiceScript.awaits_first(data, trial):
		return
	var calendar := data.calendar
	if TrialServiceScript.is_mandatory(data, trial) and trial.region_id == ExplorationScript.DESTINATION \
			and calendar.period != CalendarState.Period.NOITE and ExplorationScript.leave_error(data) == "" \
			and LessonService.lessons_at_risk(calendar, TravelRulesScript.return_steps(calendar)).is_empty():
		_do_dock_leave()
		return
	_open_choice(tr("TRIAL.WAITS").format({"place": tr(trial.place_key)}), [tr("COMMON.OK")], _on_queue_dialog_chosen)


# --- Cenário ---

## A luz do mapa (addon Lit), a mesma nos três mapas (ver map_light.gd).
func _setup_lighting() -> void:
	_lit_ambient = MapLightScript.new()
	add_child(_lit_ambient)


func _build_ground() -> void:
	SchoolGroundScript.build(self)


# --- Luta de treino ---

## Preparo para a luta por cima do hub, como o main.gd: diálogos fora da frente,
## faixa escondida, bolsa fechada, avatar parado e luz do aluno apagada (a luz do
## Lit é global e vazaria para a tela do combate).
func _enter_combat() -> void:
	OverworldUiScript.cancel_dialogs(get_tree())
	_overworld_ui.enter_combat()
	bag_ui.close()
	player.set_physics_process(false)
	_lit_ambient.suspend()


## A luta saiu: o combate tem o ambiente dele e ninguém reaplica o do hub
## sozinho.
func _exit_combat() -> void:
	_lit_ambient.resume()
	player.set_physics_process(true)
	_overworld_ui.exit_combat()
