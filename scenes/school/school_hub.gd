extends Node2D
## Hub da escola (Story 4.3): o mapa da ilha-escola, sem criaturas selvagens.
## Jogo novo, load e a volta da região acabam aqui. Os 11 lugares (e o cais)
## ficam nas células da tabela PLACES; incubadoras, estábulo, dormitório e o
## cais funcionam, e os outros 8 só avisam que ainda estão fechados (as
## histórias deles chegam depois). A cena é só o nó raiz: tudo é montado em
## código. Solo apenas (o multiplayer vai direto para a região).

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
	bag_ui = BAG_UI_SCENE.instantiate()
	add_child(bag_ui)
	## O jogador já se registrou no _ready dele (_place_player acima).
	_overworld_ui = OverworldUiScript.new()
	add_child(_overworld_ui)
	_announce_arrival(arrival)


func _exit_tree() -> void:
	IsoGrid.bounds_size = IsoGrid.GRID_SIZE
	## Quem sai do hub (para a região ou para o menu) não está mais na escola.
	GameState.set_at_school(false)


func _unhandled_input(event: InputEvent) -> void:
	## Com a incubadora, o estábulo ou um diálogo aberto o Espaço é do ui_accept
	## deles, não da bolsa.
	if event.is_action_pressed("toggle_bag") and _can_toggle_bag():
		bag_ui.toggle()
	## Comandos de debug do dia (N), do período (P), do ovo (G) e do adorno (H):
	## só no hub (o tempo não passa explorando), sem outro menu aberto.
	if OS.is_debug_build() and GameState.player != null and not _traveling \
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
	if _traveling or GameState.player == null:
		return false
	if _station_ui_open() or _save_slots_open():
		return false
	if bag_ui != null and bag_ui.visible:
		return false
	return not OverworldUiScript.dialog_open(get_tree())


## A bolsa só alterna com o mapa livre: sem viagem, estação, slots, diálogo,
## transição de chegada ou outra tela que segure o avatar.
func _can_toggle_bag() -> bool:
	return not _traveling and not _station_ui_open() and not _save_slots_open() \
			and OverworldUiScript.bag_toggle_allowed(get_tree())


func _on_place_open_requested(id: StringName) -> void:
	if not _can_open_place():
		return
	match id:
		&"incubators":
			incubator_ui.open(GameState.player)
		&"stable":
			stable_ui.open(GameState.player)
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


## Dormitório (FR39): o único lugar que cura tudo e salva.
func _open_dorm() -> void:
	_open_choice(tr("DORM.TITLE"), [tr("DORM.REST"), tr("DORM.SAVE"), tr("COMMON.CANCEL")], _on_dorm_dialog_chosen)


func _on_dorm_dialog_chosen(index: int) -> void:
	match index:
		0:
			## Descansar cura o time e o estábulo e não gasta período.
			Stable.heal_all(GameState.player.inventory)
			_open_choice(tr("DORM.RESTED"), [tr("COMMON.OK")])
		1:
			_save_slots = SaveSlotsScene.instantiate()
			add_child(_save_slots)
			_save_slots.open_for_save(_dorm_position)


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


## A derrota na região acorda o aluno no dormitório e avisa que o dia foi
## perdido. O aviso espera a transição sair, senão abriria por baixo do papel.
func _announce_arrival(arrival: StringName) -> void:
	if arrival != TravelArrivalScript.SCHOOL_DORM:
		return
	var transition := get_tree().get_first_node_in_group(TravelTransitionScript.GROUP)
	if transition != null:
		transition.tree_exited.connect(_on_arrival_transition_tree_exited, CONNECT_ONE_SHOT)
	else:
		_on_arrival_transition_tree_exited()


func _on_arrival_transition_tree_exited() -> void:
	_open_choice(tr("TRAVEL.FAINTED"), [tr("COMMON.OK")])


# --- Cenário ---

## Ambiente de luz do Lit (um por mapa), mais claro que o da região: dia na escola.
func _setup_lighting() -> void:
	var ambient := LitCanvasModulate.new()
	ambient.color = AMBIENT_COLOR
	ambient.ambient_energy = 1.0
	add_child(ambient)


func _build_ground() -> void:
	IsoMapScript.build_ground(self, GRID_SIZE, Vector2(IsoGrid.TILE_WIDTH, IsoGrid.TILE_HEIGHT), _ground_color)


func _ground_color(col: int, row: int) -> Color:
	return GROUND_COLOR_A if (col + row) % 2 == 0 else GROUND_COLOR_B
