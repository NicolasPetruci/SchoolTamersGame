extends Node2D
## Hub da escola (Story 4.3): o mapa da ilha-escola, sem criaturas selvagens.
## Jogo novo, load e a volta da região acabam aqui. Os 11 lugares (e o cais)
## ficam nas células da tabela PLACES; incubadoras, estábulo, salas, dormitório e
## o cais funcionam, e os outros 7 só avisam que ainda estão fechados (as
## histórias deles chegam depois). A cena é só o nó raiz: tudo é montado em
## código. Solo apenas (o multiplayer vai direto para a região).
## Story 4.4: o hub também apresenta os beats da história (cena provisória: um
## ChoiceDialog por beat). A fila é a `pending_beats` salva no calendário: o hub
## mostra o próximo, e só ao fechar o diálogo o beat passa para visto
## (`StoryDirector.mark_seen`). Sair da cena com o diálogo aberto não perde nada.
## Story 4.5: as aulas, a luta de treino e o evento da semana rodam no LessonFlow
## (filho do hub); enquanto ele está ocupado nada mais abre. O dormitório passa o
## tempo: Descansar gasta 1 período e Dormir vai para a manhã seguinte.

const IsoMapScript := preload("res://scenes/common/iso_map.gd")
const IncubatorStationScript := preload("res://scenes/main/incubator_station.gd")
const StableStationScript := preload("res://scenes/main/stable_station.gd")
const SchoolPlaceScript := preload("res://scenes/school/school_place.gd")
const IncubatorUIScene := preload("res://scenes/incubator/incubator_ui.tscn")
const StableUIScene := preload("res://scenes/stable/stable_ui.tscn")
const SaveSlotsScene := preload("res://scenes/save_slots/save_slots.tscn")
const TravelTransitionScript := preload("res://scenes/common/travel_transition.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")
const ExplorationScript := preload("res://systems/exploration/exploration.gd")
const TravelRulesScript := preload("res://systems/exploration/travel_rules.gd")
const LessonFlowScript := preload("res://scenes/school/lesson_flow.gd")

const REGION_SCENE := "res://scenes/main/main.tscn"
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const BAG_UI_SCENE := preload("res://scenes/bag_ui/bag_ui.tscn")

## Tamanho da grade do hub (maior que o da região): os 12 pontos precisam ficar
## a mais de 2 × INTERACT_DISTANCE uns dos outros, para o E de perto de um não
## abrir outro.
const GRID_SIZE := 18

## Célula (coluna, linha) de cada lugar: os 11 da escola e o cais. Sem sorteio:
## o hub não usa o Dice.world.
const PLACES := {
	&"classrooms": Vector2i(1, 4),
	&"incubators": Vector2i(5, 1),
	&"stable": Vector2i(10, 1),
	&"shop": Vector2i(15, 1),
	&"courtyard": Vector2i(10, 8),
	&"library": Vector2i(6, 10),
	&"canteen": Vector2i(1, 10),
	&"dorm": Vector2i(6, 16),
	&"observatory": Vector2i(1, 16),
	&"arenas": Vector2i(16, 8),
	&"principal": Vector2i(13, 16),
	&"dock": Vector2i(16, 13),
}
## Onde o aluno aparece em relação à porta do lugar: uma célula à frente.
const SPAWN_OFFSET := Vector2i(0, 1)

## Chão de pedra/pátio: duas tonalidades em xadrez (sem sorteio).
const GROUND_COLOR_A := Color(0.62, 0.60, 0.55)
const GROUND_COLOR_B := Color(0.56, 0.54, 0.50)
const AMBIENT_COLOR := Color(0.55, 0.55, 0.62)

var bag_ui: CanvasLayer
var incubator_ui: CanvasLayer
var stable_ui: CanvasLayer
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
## Luz do hub: reaplicada quando a luta de treino acaba (o combate tem a dele).
var _lit_ambient: LitCanvasModulate
## Ids das opções do dormitório, paralelos aos botões: o "Descansar" some à noite.
var _dorm_options: Array[StringName] = []
## Chave do aviso do dormitório que ainda espera para abrir (banner de semana nova,
## viagem, aula ou outro diálogo na frente). Vazio = nada esperando.
var _pending_notice_key := ""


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
	var arrival := GameState.travel_arrival
	_place_player(SaveManager.pending_load_data != null, arrival)
	GameState.travel_arrival = TravelArrivalScript.NONE
	LessonService.ensure_schedule(GameState.player)
	bag_ui = BAG_UI_SCENE.instantiate()
	add_child(bag_ui)
	## O jogador já se registrou no _ready dele (_place_player acima).
	_overworld_ui = OverworldUiScript.new()
	add_child(_overworld_ui)
	_lesson_flow = LessonFlowScript.new()
	_lesson_flow.enter_combat = _enter_combat
	_lesson_flow.exit_combat = _exit_combat
	add_child(_lesson_flow)
	_announce_arrival(arrival)


## Mesmo padrão da faixa do calendário: conecta ao entrar na árvore, com guarda, e
## desconecta ao sair.
func _enter_tree() -> void:
	if not GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.connect(_on_game_events_beat_pending)


func _exit_tree() -> void:
	if GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.disconnect(_on_game_events_beat_pending)
	IsoGrid.bounds_size = IsoGrid.GRID_SIZE
	## Quem sai do hub (para a região ou para o menu) não está mais na escola.
	GameState.set_at_school(false)


## Re-tenta a fila quando algo (diálogo, transição, outra tela) a segurava: a
## guarda não tem sinal de saída. Barato: só age com a chegada pronta, sem diálogo
## de beat e com algo a mostrar no calendário do jogador (beats pendentes ou o
## evento do período atual), sem alocar nada.
func _process(_delta: float) -> void:
	if not _arrival_done or is_instance_valid(_beat_dialog):
		return
	## O aviso do dormitório vem antes do beat e do evento.
	if _pending_notice_key != "":
		_show_pending_notice()
		return
	var data := GameState.player
	if data == null or data.calendar == null:
		return
	if not data.calendar.pending_beats.is_empty():
		_show_next_beat()
	elif LessonService.current_event(data.calendar) != null:
		_show_next_event()


func _unhandled_input(event: InputEvent) -> void:
	## Com a incubadora, o estábulo ou um diálogo aberto o Espaço é do ui_accept
	## deles, não da bolsa.
	if event.is_action_pressed("toggle_bag") and _can_toggle_bag():
		bag_ui.toggle()
	## Comandos de debug do dia (N), do período (P), do ovo (G) e do adorno (H):
	## só no hub (o tempo não passa explorando), sem outro menu aberto.
	if OS.is_debug_build() and GameState.player != null and not _traveling and not _lesson_flow.is_busy() \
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
	stable_ui = StableUIScene.instantiate()
	add_child(stable_ui)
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


## Uma das telas das estações (incubadora ou estábulo) está aberta.
func _station_ui_open() -> bool:
	return (incubator_ui != null and incubator_ui.is_open()) or (stable_ui != null and stable_ui.is_open())


func _save_slots_open() -> bool:
	return is_instance_valid(_save_slots) and not _save_slots.is_queued_for_deletion()


## Os lugares só abrem sem outro menu do mapa (bolsa, estações, diálogo, tela de
## slots) e antes de a viagem começar (revisão da 3.2).
func _can_open_place() -> bool:
	if _traveling or GameState.player == null or _lesson_flow.is_busy():
		return false
	if _station_ui_open() or _save_slots_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	return not OverworldUiScript.dialog_open(get_tree())


## A bolsa só alterna com o mapa livre: sem viagem, estação, slots, diálogo,
## transição de chegada ou outra tela que segure o avatar.
func _can_toggle_bag() -> bool:
	return not _traveling and not _lesson_flow.is_busy() and not _station_ui_open() and not _save_slots_open() \
			and OverworldUiScript.bag_toggle_allowed(get_tree())


func _on_place_open_requested(id: StringName) -> void:
	if not _can_open_place():
		return
	match id:
		&"incubators":
			incubator_ui.open(GameState.player)
		&"stable":
			stable_ui.open(GameState.player)
		&"classrooms":
			_lesson_flow.open_classrooms()
		&"dorm":
			_open_dorm()
		&"dock":
			_open_choice(tr("TRAVEL.LEAVE_PROMPT"), [tr("COMMON.YES"), tr("COMMON.NO")], _on_dock_dialog_chosen)
		_:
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
	match _dorm_options[index]:
		&"rest":
			## Descansar cura o time, o estábulo e o aluno, e gasta 1 período.
			_restore_everyone()
			Calendar.advance_period(GameState.player)
			_open_dorm_notice("DORM.RESTED")
		&"sleep":
			_restore_everyone()
			Calendar.advance_to_next_day(GameState.player)
			_open_dorm_notice("DORM.SLEPT")
		&"save":
			_save_slots = SaveSlotsScene.instantiate()
			add_child(_save_slots)
			_save_slots.open_for_save(_dorm_position)


func _restore_everyone() -> void:
	Stable.heal_all(GameState.player.inventory)
	StudentProgression.restore(GameState.player.student)


## O aviso do dormitório espera quem estiver na frente (banner de semana nova,
## viagem, aula, outro diálogo) em vez de sumir: a chave fica guardada e o
## `_process` tenta de novo.
func _open_dorm_notice(key: String) -> void:
	_pending_notice_key = key
	_show_pending_notice()


func _show_pending_notice() -> void:
	if _pending_notice_key == "" or _overlay_blocked():
		return
	var key := _pending_notice_key
	_pending_notice_key = ""
	_open_choice(tr(key), [tr("COMMON.OK")])


## Posição gravada no save: o aluno acorda no dormitório ao carregar.
func _dorm_position() -> Vector2:
	return cell_to_iso(spawn_cell(&"dorm"))


func _on_dock_dialog_chosen(index: int) -> void:
	if index != 0:
		return
	var result := ExplorationScript.leave(GameState.player)
	if not result["ok"]:
		match result["error"]:
			TravelRulesScript.ERR_ALREADY_EXPLORED:
				_open_choice(tr("TRAVEL.ALREADY_EXPLORED"), [tr("COMMON.OK")])
			TravelRulesScript.ERR_TEAM_EXHAUSTED:
				_open_choice(tr("TRAVEL.TEAM_EXHAUSTED"), [tr("COMMON.OK")])
		return
	## A saída não mexe no relógio: a exploração acontece no período atual.
	_traveling = true
	GameState.travel_arrival = TravelArrivalScript.REGION
	_go_to_scene("TRAVEL.DEPARTING", REGION_SCENE)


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


## Fim da cadeia de chegada: a tela de pontos pendentes, os beats e o evento.
func _finish_arrival() -> void:
	_arrival_done = true
	## Pontos de atributo pendentes vêm antes dos beats e do evento.
	_lesson_flow.open_level_up()
	_show_next_beat()
	_show_next_event()


# --- Beats da história ---

## Um beat entrou na fila. Abre no fim do quadro, e não aqui: o sinal vem de dentro
## da emissão do period_changed, e o diálogo abriria antes dos outros ouvintes dele.
func _on_game_events_beat_pending(_beat_id: StringName) -> void:
	_show_next_beat.call_deferred()


## Abre o próximo beat pendente, se nada está no caminho: a chegada em andamento,
## outro diálogo, a viagem, uma transição ou outra tela que segure o avatar. O
## `_process` tenta de novo. O beat só sai da fila quando o diálogo fecha.
func _show_next_beat() -> void:
	if is_instance_valid(_beat_dialog) or _overlay_blocked():
		return
	var beat := StoryDirector.next_pending(GameState.player)
	if beat == null:
		return
	var text := "%s\n\n%s" % [tr(beat.title_key), tr(beat.text_key)]
	_beat_showing_id = beat.id
	_beat_dialog = OverworldUiScript.open_choice(self, text, [tr("STORY.CONTINUE")], _on_beat_dialog_chosen)


## Algo no caminho de um diálogo novo: a chegada em andamento, a viagem, outro
## diálogo, uma transição, outra tela que segure o avatar, uma aula rolando ou o
## banner de semana nova (o diálogo abriria por baixo dele, já aceitando Enter e Esc).
func _overlay_blocked() -> bool:
	return not _arrival_done or _traveling or _lesson_flow.is_busy() \
			or (is_instance_valid(_overworld_ui) and _overworld_ui.has_banner()) \
			or OverworldUiScript.dialog_open(get_tree()) \
			or get_tree().get_first_node_in_group(&"blocks_player_movement") != null \
			or get_tree().get_first_node_in_group(TravelTransitionScript.GROUP) != null


## Abre o evento da semana quando o período dele chegou, sem beat pendente (o beat
## vem primeiro) e com as mesmas guardas do beat. Só marca como respondido quando o
## jogador responde.
func _show_next_event() -> void:
	var data := GameState.player
	if data == null or data.calendar == null or not data.calendar.pending_beats.is_empty():
		return
	var event := LessonService.current_event(data.calendar)
	if event == null or is_instance_valid(_beat_dialog) or _overlay_blocked():
		return
	_lesson_flow.start_event(event)


## O jogador fechou o diálogo (Continuar ou cancelar): o beat foi visto. O diálogo
## ainda está saindo da árvore, então o próximo abre no fim do quadro.
func _on_beat_dialog_chosen(_index: int) -> void:
	StoryDirector.mark_seen(GameState.player, _beat_showing_id)
	_beat_showing_id = &""
	_beat_dialog = null
	_show_next_beat.call_deferred()
	_show_next_event.call_deferred()


# --- Cenário ---

## Ambiente de luz do Lit (um por mapa), mais claro que o da região: dia na escola.
func _setup_lighting() -> void:
	_lit_ambient = LitCanvasModulate.new()
	_lit_ambient.color = AMBIENT_COLOR
	_lit_ambient.ambient_energy = 1.0
	add_child(_lit_ambient)


func _build_ground() -> void:
	IsoMapScript.build_ground(self, GRID_SIZE, Vector2(IsoGrid.TILE_WIDTH, IsoGrid.TILE_HEIGHT), _ground_color)


func _ground_color(col: int, row: int) -> Color:
	return GROUND_COLOR_A if (col + row) % 2 == 0 else GROUND_COLOR_B


# --- Luta de treino ---

## Preparo para a luta por cima do hub, como o main.gd: diálogos fora da frente,
## faixa escondida, bolsa fechada, avatar parado e tochas apagadas (a luz do Lit é
## global e vazaria para a tela do combate).
func _enter_combat() -> void:
	OverworldUiScript.cancel_dialogs(get_tree())
	_overworld_ui.enter_combat()
	bag_ui.close()
	player.set_physics_process(false)
	_set_torches_enabled(false)


## A luta saiu: o combate tem o ambiente dele (mais escuro) e ninguém reaplica o do
## hub sozinho, então ele é reaplicado aqui.
func _exit_combat() -> void:
	_lit_ambient.color = _lit_ambient.color
	_set_torches_enabled(true)
	player.set_physics_process(true)
	_overworld_ui.exit_combat()


func _set_torches_enabled(value: bool) -> void:
	for player_node in get_tree().get_nodes_in_group("player"):
		if player_node.has_method("set_torch_enabled"):
			player_node.set_torch_enabled(value)
