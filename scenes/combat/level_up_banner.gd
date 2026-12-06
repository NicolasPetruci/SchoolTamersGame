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
const COLOR_TITLE := Color(1.0, 0.85, 0.3)
const COLOR_TEXT := Color(0.95, 0.95, 0.95)
const COLOR_MUTED := Color(0.7, 0.7, 0.75)

var _label: Label
var _backdrop: ColorRect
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
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_gui_input)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)
	column.add_child(_make_label(tr("COMBAT.LEVEL_UP_TITLE"), 36, COLOR_TITLE))
	_label = _make_label("\n".join(lines(events)), 22, COLOR_TEXT)
	column.add_child(_label)
	column.add_child(_make_label(tr("COMBAT.BANNER_CONTINUE"), 16, COLOR_MUTED))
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


func _input(event: InputEvent) -> void:
	if _closed or not event.is_action_pressed(&"ui_accept"):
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


func _make_label(content: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
