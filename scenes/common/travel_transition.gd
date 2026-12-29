class_name TravelTransition
extends CanvasLayer
## Transição diegética da viagem (Story 4.3, UX-DR15): a "página do caderno
## virando" entre o hub e a região (nunca um spinner). Cobre a tela com o papel
## do caderno e um texto curto, troca a cena no meio e sai. É filha da RAIZ da
## árvore (não da cena atual) para sobreviver ao change_scene_to_file, e se
## libera sozinha. Enquanto vive, o avatar não anda e o mouse não clica por baixo.

signal finished

## Banners e transição (tabela de camadas do project-context).
const LAYER := 28
## Tempos (s): cobrir, segurar (a troca de cena acontece aqui no meio) e
## descobrir. Total curto, ~1 s.
const COVER_TIME := 0.3
const HOLD_TIME := 0.4
const UNCOVER_TIME := 0.3
const TOTAL_DURATION := COVER_TIME + HOLD_TIME + UNCOVER_TIME
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Grupo para quem chega na cena nova esperar a transição acabar.
const GROUP := &"travel_transition"
## Cores da DESIGN.md: papel do caderno e tinta.
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const LoadTimer := preload("res://common/load_timer.gd")
const PAPER_THEME := preload(UiTheme.PAPER_PATH)

var _root: Control
var _background: ColorRect
var _label: Label
var _change: Callable
var _tween: Tween


func _init() -> void:
	layer = LAYER


## Cria a transição na raiz e a inicia: cobre, troca para `scene_path` e sai.
## `text_key` é a chave de tradução do texto curto.
static func go(tree: SceneTree, text_key: String, scene_path: String) -> TravelTransition:
	var transition := TravelTransition.new()
	tree.root.add_child(transition)
	## O jogador só volta a agir quando a transição sai (Story 10.8, NFR2).
	transition.finished.connect(LoadTimer.since.bind("content",
			"Entrada em %s" % scene_path.get_file().get_basename(), Time.get_ticks_msec()))
	transition.start(text_key, func() -> void: tree.change_scene_to_file(scene_path))
	return transition


## Exige estar na árvore. `change` roda uma vez, com a tela coberta (nos testes
## é um callable injetado em vez da troca de cena de verdade); `time_scale`
## acelera só nos testes.
func start(text_key: String, change: Callable, time_scale: float = 1.0) -> void:
	assert(is_inside_tree(), "TravelTransition.start exige a transição na árvore")
	_change = change
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	add_to_group(GROUP)
	_build_ui(tr(text_key))
	_tween = create_tween()
	_tween.set_speed_scale(time_scale)
	_tween.tween_property(_root, "modulate:a", 1.0, COVER_TIME)
	_tween.tween_callback(_on_tween_covered)
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_property(_root, "modulate:a", 0.0, UNCOVER_TIME)
	_tween.finished.connect(_on_tween_finished)


## Fundo de papel que pega o mouse (para os testes).
func background() -> Control:
	return _background


func text() -> String:
	return _label.text if _label != null else ""


# --- Interno ---

func _on_tween_covered() -> void:
	if _change.is_valid():
		_change.call()


func _on_tween_finished() -> void:
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	remove_from_group(GROUP)
	finished.emit()
	queue_free()


func _build_ui(content: String) -> void:
	## Começa transparente: o tween cobre a tela aos poucos.
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	_root.theme = PAPER_THEME
	add_child(_root)

	## Nada clica por baixo durante a troca.
	_background = ColorRect.new()
	_background.color = T.PAPER
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_label = Label.new()
	_label.text = content
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.focus_mode = Control.FOCUS_NONE
	_label.theme_type_variation = UiTheme.LABEL_TITLE
	center.add_child(_label)
