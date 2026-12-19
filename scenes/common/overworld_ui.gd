class_name OverworldUi
extends Node
## HUD do tempo nos mapas do solo (Story 4.2, extraído do main.gd na 4.3 para o
## hub e a região usarem o mesmo código): a faixa do calendário e o banner
## "NOVA SEMANA". O banner é um por vez e não nasce durante um combate; ao
## entrar em combate a faixa some e o banner que estiver na tela é liberado.
## Se a semana vira com a cena de saída (`defer_banners`, na volta ou no
## desmaio), o banner morreria na troca: fica em GameState.pending_week_banner
## e o mapa seguinte o mostra, depois que a transição sair.
## Também guarda os helpers comuns do hub e da região: a pergunta "há um
## diálogo do overworld aberto?" das guardas, abrir/cancelar diálogos e a
## guarda da bolsa.

const CalendarStripScript := preload("res://scenes/hud/calendar_strip.gd")
const WeekBannerScript := preload("res://scenes/hud/week_banner.gd")
## Grupo dos diálogos do overworld (os ChoiceDialog).
const OVERWORLD_DIALOG_GROUP := &"overworld_dialog"
const ChoiceDialogScript := preload("res://scenes/common/choice_dialog.gd")
const TravelTransitionScript := preload("res://scenes/common/travel_transition.gd")
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"

var calendar_strip: CanvasLayer
## Ligado pela cena que está para sair (volta ou desmaio): a semana que virar
## daí em diante não vira banner aqui, vai para GameState.pending_week_banner.
var defer_banners := false
var _week_banner: CanvasLayer
var _in_combat := false


## Algum diálogo do overworld está aberto (camada 15).
static func dialog_open(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(OVERWORLD_DIALOG_GROUP):
		if not node.is_queued_for_deletion():
			return true
	return false


## Abre um ChoiceDialog filho de `parent`; `on_chosen` recebe o índice
## (-1 = cancelado). Devolve o diálogo.
static func open_choice(parent: Node, text: String, options: Array[String], on_chosen: Callable = Callable()) -> ChoiceDialog:
	var dialog: ChoiceDialog = ChoiceDialogScript.new()
	parent.add_child(dialog)
	if on_chosen.is_valid():
		dialog.chosen.connect(on_chosen)
	dialog.open(text, options)
	return dialog


## Fecha todo diálogo aberto como cancelado (a luta que começa os tira da frente).
static func cancel_dialogs(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(OVERWORLD_DIALOG_GROUP):
		if node.has_method("cancel") and not node.is_queued_for_deletion():
			node.cancel()


## A bolsa (Espaço) só alterna com o mapa livre: sem diálogo, sem transição de
## viagem e sem outra tela que segure o avatar (slots, estações, repertório).
## A bolsa em si não entra no grupo, então fechar com Espaço continua valendo.
static func bag_toggle_allowed(tree: SceneTree) -> bool:
	return not dialog_open(tree) \
			and tree.get_first_node_in_group(TravelTransitionScript.GROUP) == null \
			and tree.get_first_node_in_group(MOVEMENT_BLOCKER_GROUP) == null


## O Caderno (Story 4.7) abre com o mapa livre, a mesma regra da bolsa: sem diálogo,
## sem transição de viagem e sem outra tela que segure o avatar. Cada mapa soma as
## condições dele (bolsa fechada, viagem, combate, multiplayer, banner).
static func notebook_allowed(tree: SceneTree) -> bool:
	return bag_toggle_allowed(tree)


## O jogador já se registrou (player.gd) antes de este nó entrar na árvore.
func _ready() -> void:
	calendar_strip = CalendarStripScript.new()
	add_child(calendar_strip)
	calendar_strip.refresh(GameState.player)
	GameEvents.week_started.connect(_on_game_events_week_started)
	_show_pending_banner()


func _exit_tree() -> void:
	if GameEvents.week_started.is_connected(_on_game_events_week_started):
		GameEvents.week_started.disconnect(_on_game_events_week_started)


## Combate começou: esconde a faixa e libera o banner que estiver na tela.
func enter_combat() -> void:
	_in_combat = true
	if calendar_strip != null:
		calendar_strip.visible = false
	if is_instance_valid(_week_banner):
		_week_banner.queue_free()
		_week_banner = null


func exit_combat() -> void:
	_in_combat = false
	if calendar_strip != null:
		calendar_strip.visible = true


## Há um banner na tela (para os testes).
func has_banner() -> bool:
	return is_instance_valid(_week_banner)


func banner_subtitle() -> String:
	return _week_banner.subtitle_text() if has_banner() else ""


func _on_game_events_week_started(week: int) -> void:
	if defer_banners:
		GameState.pending_week_banner = week
		return
	_show_banner(week)


func _show_banner(week: int) -> void:
	if _in_combat or is_instance_valid(_week_banner):
		return
	_week_banner = WeekBannerScript.new()
	add_child(_week_banner)
	_week_banner.setup(week)


## Chegando de uma viagem em que a semana virou: mostra o banner guardado, mas
## só depois que a transição de chegada sair (senão nasceria por baixo do papel).
func _show_pending_banner() -> void:
	var week := GameState.pending_week_banner
	if week <= 0:
		return
	GameState.pending_week_banner = 0
	var transition := get_tree().get_first_node_in_group(TravelTransitionScript.GROUP)
	if transition != null:
		transition.tree_exited.connect(_show_banner.bind(week), CONNECT_ONE_SHOT)
	else:
		_show_banner(week)
