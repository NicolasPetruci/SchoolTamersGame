class_name LevelUpBanner
extends CanvasLayer
## Banner do fim da vitória com quem subiu de nível ou evoluiu (Story 3.5,
## decisão do Project Lead). Fica acima da UI do combate e só sai com clique,
## Enter ou Espaço; o combate espera o `closed` para terminar a luta.
## Montado em código, como as outras telas.
## Input (revisão da 3.5): o fundo escuro pega o mouse (STOP), senão o clique
## cai na grade do combate e nunca chega aqui; a roda não fecha. A tecla é lida
## no _input, antes da GUI, para o Enter não apertar o botão com foco por baixo.

signal closed

const LAYER := 28
const LINES_WIDTH := 420
const LINE_HEIGHT := 17
const LINES_MAX_HEIGHT := 221
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const BigText := preload("res://scenes/common/big_text.gd")
const SCROLL_STEP := 34

var _label: Label
var _backdrop: ColorRect
var _scroll: ScrollContainer
var _closed := false


## Linhas do banner a partir dos eventos da vitória. Cada evento:
## {"name": String, "level": int, "evolutions": [{"species", "stage"}]}.
## Uma linha de subida por criatura e uma por estágio de evolução.
static func lines(events: Array) -> Array[String]:
	var out: Array[String] = []
	for event: Dictionary in events:
		out.append(TranslationServer.translate("COMBAT.LEVEL_UP_LINE").format({
			"name": event.get("name", ""), "level": event.get("level", 0)}))
		for evo: Dictionary in event.get("evolutions", []):
			out.append(TranslationServer.translate("COMBAT.EVOLVED_LINE").format({
				"name": event.get("name", ""), "species": evo.get("species", ""), "stage": evo.get("stage", "")}))
	return out


func _init() -> void:
	layer = LAYER


func setup(events: Array) -> void:
	var dim := ColorRect.new()
	_backdrop = dim
	dim.color = T.scrim(0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_gui_input)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	## Painel próprio: o texto não se mistura ao HUD do combate atrás do véu.
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", T.SPACE_3)
	panel.add_child(column)
	column.add_child(_make_label(tr("COMBAT.LEVEL_UP_TITLE"), UiTheme.LABEL_TITLE))
	## Um pouco depois, para não encavalar com a fanfarra da vitória.
	var evolved := events.any(func(event: Dictionary) -> bool: return not (event.get("evolutions", []) as Array).is_empty())
	if is_inside_tree():
		Sfx.play(&"evolucao" if evolved else &"nivel", 1.2)
	_label = _make_label("\n".join(lines(events)), &"")
	## Muitas subidas de uma vez rolam em vez de passar da tela.
	var scroll := ScrollContainer.new()
	_scroll = scroll
	StickScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	var line_count := lines(events).size()
	scroll.custom_minimum_size = Vector2(LINES_WIDTH, mini(line_count * LINE_HEIGHT, LINES_MAX_HEIGHT))
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(_label)
	column.add_child(scroll)
	## Com o texto maior a linha é mais alta que LINE_HEIGHT: mede o texto.
	if BigText.on():
		_label.minimum_size_changed.connect(func() -> void:
			scroll.custom_minimum_size.y = minf(_label.get_combined_minimum_size().y, LINES_MAX_HEIGHT))
	var hint := InputGlyph.row([&"ui_accept", tr("COMBAT.BANNER_CONTINUE")], UiTheme.LABEL_MUTED)
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(hint)
	## Nenhum botão do combate fica com foco por baixo do banner.
	if is_inside_tree():
		get_viewport().gui_release_focus()


## Texto das linhas (para os testes e para leitura).
func text() -> String:
	return _label.text if _label != null else ""


## Fundo escuro que pega o clique (para os testes).
func backdrop() -> Control:
	return _backdrop


## Fecha uma vez só e avisa o combate.
func close() -> void:
	if _closed:
		return
	_closed = true
	visible = false
	closed.emit()


## A lista comprida rola com cima e baixo.
func scroll_area() -> ScrollContainer:
	return _scroll


func _input(event: InputEvent) -> void:
	if _closed:
		return
	for entry: Array in [[&"ui_down", SCROLL_STEP], [&"ui_up", -SCROLL_STEP]]:
		if event.is_action_pressed(entry[0], true):
			get_viewport().set_input_as_handled()
			_scroll.scroll_vertical += entry[1]
			return
	if not event.is_action_pressed(&"ui_accept"):
		return
	get_viewport().set_input_as_handled()
	close()


## Clique (esquerdo ou direito) no fundo fecha; a roda e o resto só são
## engolidos pelo STOP, para não mexer na grade por baixo.
func _on_dim_gui_input(event: InputEvent) -> void:
	if _closed or not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and (mouse.button_index == MOUSE_BUTTON_LEFT or mouse.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		close()


func _make_label(content: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.theme_type_variation = variation
	return label