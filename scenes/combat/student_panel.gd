extends PanelContainer
## Painel do aluno no combate (Story 2.3, UX-DR7; DESIGN.md "Painel do aluno").
## Retrato, Vida/Vigor/Energia da classe, a gema da ação da rodada e o botão
## Intervir. Só lê: quem decide se a ação está livre é o CombatState, e o
## Intervir só avisa (o combate abre o menu do aluno, Story 2.4).
##
## Entra por preload (sem class_name). UI por código em _build_ui().

const StudentLook := preload("res://scenes/common/student_look.gd")

## Cores da DESIGN.md.
const COLOR_PANEL := Color("#222b47")   ## night-700
const COLOR_BORDER := Color("#3a4466")  ## night-500
const COLOR_TEXT := Color("#f2ecdd")    ## text-light
const COLOR_FOCUS := Color("#f2c14e")   ## star-gold
const COLOR_HEALTH := Color("#5fbf5a")
const COLOR_VIGOR := Color("#e8a33d")
const COLOR_ENERGY := Color("#5b8def")
const COLOR_ACTION_READY := Color("#7fe3ff")  ## reaction
const COLOR_ACTION_SPENT := Color("#3a4466")  ## night-500

## Retrato de 16×16 (resolução base) mostrado em escala inteira.
const PORTRAIT_SIZE := 16
const PORTRAIT_SCALE := 3
const GEM_SIZE := 14
const BAR_WIDTH := 150.0

## O jogador pediu a ação do aluno (botão ou ação `student_intervene`) com a
## ação livre. O combate abre o menu de skills e itens (Story 2.4).
signal intervene_requested

## Se o combate aceita intervir agora (o combate liga: fora da troca
## obrigatória e antes do fim). O turno inimigo vale (GDD: a qualquer momento).
var can_intervene: Callable = func() -> bool: return true

var _student: StudentData
var _action_available := false
var _built := false

var _portrait: ColorRect
var _name_label: Label
## &"vida" | &"vigor" | &"energia" -> {bar: ProgressBar, label: Label}
var _bars: Dictionary = {}
var _gem: Panel
var _gem_style: StyleBoxFlat
var _action_label: Label
var _intervene_btn: Button


## Liga o painel ao aluno da luta e desenha (ação começa apagada até a rodada).
func bind(student: StudentData) -> void:
	_student = student
	if not _built:
		_build_ui()
	refresh(_action_available)


## Relê os recursos do aluno e mostra a ação da rodada livre ou gasta.
func refresh(action_available: bool) -> void:
	_action_available = action_available
	if not _built or _student == null:
		return
	_name_label.text = _student.student_name
	_portrait.color = StudentLook.appearance_color(_student.appearance_index)
	_set_bar(&"vida", tr("RESOURCE.VIDA"), _student.vida)
	_set_bar(&"vigor", tr("RESOURCE.VIGOR"), _student.vigor)
	_set_bar(&"energia", tr(_student.energy_resource_key) if _student.energy_resource_key != "" else tr("RESOURCE.ENERGY"), _student.energia)
	_gem_style.bg_color = COLOR_ACTION_READY if action_available else COLOR_ACTION_SPENT
	_action_label.text = tr("COMBAT.STUDENT_ACTION_READY") if action_available else tr("COMBAT.STUDENT_ACTION_SPENT")
	_gem.tooltip_text = _action_label.text
	_intervene_btn.disabled = not _intervene_allowed()


## Pedido de intervir (do botão ou da tecla): só passa com a ação livre e com
## o combate aceitando (sem troca obrigatória aberta, luta não acabada).
func request_intervene() -> void:
	if not _intervene_allowed():
		return
	intervene_requested.emit()


func _intervene_allowed() -> bool:
	return _action_available and can_intervene.call()


# --- API de teste ---

func is_action_lit() -> bool:
	return _action_available


func gem_color() -> Color:
	return _gem_style.bg_color


func action_text() -> String:
	return _action_label.text


func portrait_color() -> Color:
	return _portrait.color


func intervene_button() -> Button:
	return _intervene_btn


## (atual, máximo) mostrados na barra.
func bar_values(key: StringName) -> Vector2i:
	var bar: ProgressBar = _bars[key].bar
	return Vector2i(int(bar.value), int(bar.max_value))


func bar_text(key: StringName) -> String:
	return _bars[key].label.text


# --- Construção ---

func _build_ui() -> void:
	_built = true
	## O painel fica por cima da grade (que ocupa a tela toda): só o botão pega
	## o mouse; o resto deixa clique, mira, zoom e arrasto passarem às células.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)

	## Topo: retrato, nome e a gema com o texto da ação (não só cor).
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)

	_portrait = ColorRect.new()
	_portrait.custom_minimum_size = Vector2.ONE * PORTRAIT_SIZE * PORTRAIT_SCALE
	header.add_child(_portrait)

	var name_column := VBoxContainer.new()
	name_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_column)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", COLOR_TEXT)
	name_column.add_child(_name_label)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	name_column.add_child(action_row)

	_gem = Panel.new()
	_gem.custom_minimum_size = Vector2(GEM_SIZE, GEM_SIZE)
	_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gem_style = StyleBoxFlat.new()
	_gem_style.bg_color = COLOR_ACTION_SPENT
	_gem_style.border_color = COLOR_BORDER
	_gem_style.set_border_width_all(1)
	_gem_style.set_corner_radius_all(GEM_SIZE / 2)
	_gem.add_theme_stylebox_override("panel", _gem_style)
	action_row.add_child(_gem)

	_action_label = Label.new()
	_action_label.add_theme_color_override("font_color", COLOR_TEXT)
	_action_label.add_theme_font_size_override("font_size", 12)
	action_row.add_child(_action_label)

	_add_bar(column, &"vida", COLOR_HEALTH)
	_add_bar(column, &"vigor", COLOR_VIGOR)
	_add_bar(column, &"energia", COLOR_ENERGY)

	_intervene_btn = Button.new()
	_intervene_btn.text = tr("COMBAT.INTERVENE")
	_intervene_btn.custom_minimum_size = Vector2(0, 28)
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	_intervene_btn.add_theme_stylebox_override("focus", focus_style)
	## Sem foco: no controle o Intervir é o Y (ação student_intervene), e um
	## botão focado roubaria o Espaço/A (ui_accept) da bolsa e do menu de ação.
	_intervene_btn.focus_mode = Control.FOCUS_NONE
	_intervene_btn.pressed.connect(request_intervene)
	column.add_child(_intervene_btn)
	_ignore_mouse_except_button(self)


## Contêineres, rótulos, barras e gema não seguram o mouse (só o botão).
func _ignore_mouse_except_button(node: Node) -> void:
	for child in node.get_children():
		if child is Control and child != _intervene_btn:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse_except_button(child)


func _add_bar(parent: Control, key: StringName, color: Color) -> void:
	var label := Label.new()
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.add_theme_font_size_override("font_size", 12)
	parent.add_child(label)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(BAR_WIDTH, 8)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	var background := StyleBoxFlat.new()
	background.bg_color = COLOR_BORDER
	bar.add_theme_stylebox_override("background", background)
	parent.add_child(bar)
	_bars[key] = {"bar": bar, "label": label}


func _set_bar(key: StringName, label_text: String, stat: Stat) -> void:
	var entry: Dictionary = _bars[key]
	var bar: ProgressBar = entry.bar
	bar.max_value = maxi(stat.max_value, 1)
	bar.value = stat.current_value
	entry.label.text = tr("COMBAT.STUDENT_BAR").format({"label": label_text, "current": stat.current_value, "max": stat.max_value})
