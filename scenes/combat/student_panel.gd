extends PanelContainer
## Painel do aluno no combate (Story 2.3, UX-DR7; DESIGN.md "Painel do aluno").
## Retrato, Vida/Vigor/Energia da classe, a gema da ação da rodada e o botão
## Intervir. Só lê: quem decide se a ação está livre é o CombatState, e o
## Intervir só avisa (o combate abre o menu do aluno, Story 2.4).
##
## Entra por preload (sem class_name). UI por código em _build_ui().

const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const StudentLook := preload("res://scenes/common/student_look.gd")

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Cores da DESIGN.md.
const COLOR_ACTION_READY := T.REACTION
const COLOR_ACTION_SPENT := T.NIGHT_500

const ArtLibrary := preload("res://common/art_library.gd")
const HudBar := preload("res://scenes/combat/hud/hud_bar.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")

## Retrato de 16×16 (resolução base) mostrado em escala inteira.
const PORTRAIT_SIZE := 16
const PORTRAIT_SCALE := 2
const GEM_SIZE := 8
## Moldura da cor de aparência em volta do retrato.
const FRAME_WIDTH := 3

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
var _art: TextureRect
## Fundo neutro atrás do sprite: a roupa tem a cor de aparência e sumiria nela.
var _backdrop: ColorRect
var _name_label: Label
## &"vida" | &"vigor" | &"energia" -> HudBar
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
	## Com arte, o sprite vai sobre um fundo neutro e a cor do preset vira a
	## moldura (Story 9.5); sem arte, a cor enche o quadro.
	_art.texture = ArtLibrary.student_icon(_student, PORTRAIT_SCALE)
	_backdrop.visible = _art.texture != null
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
	return (_bars[key] as HudBar).value()


func bar_text(key: StringName) -> String:
	return (_bars[key] as HudBar).text()


# --- Construção ---

func _build_ui() -> void:
	_built = true
	## O painel fica por cima da grade (que ocupa a tela toda): só o botão pega
	## o mouse; o resto deixa clique, mira, zoom e arrasto passarem às células.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(HudLayout.SIDE_WIDTH, 0)

	theme_type_variation = UiTheme.PANEL_HUD
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", T.SPACE_1 / 2)
	add_child(column)

	## Topo: retrato, nome e a gema com o texto da ação (não só cor).
	var header := HBoxContainer.new()
	column.add_child(header)

	_portrait = ColorRect.new()
	_portrait.custom_minimum_size = Vector2.ONE * (PORTRAIT_SIZE * PORTRAIT_SCALE + 2 * FRAME_WIDTH)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(_portrait)

	_backdrop = ColorRect.new()
	_backdrop.color = T.NIGHT_900
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, FRAME_WIDTH)
	_portrait.add_child(_backdrop)

	_art = TextureRect.new()
	_art.name = "Art"
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_portrait.add_child(_art)

	var name_column := VBoxContainer.new()
	name_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_column)

	_name_label = Label.new()
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.custom_minimum_size = Vector2(HudLayout.SIDE_WIDTH - 72.0, 0)
	name_column.add_child(_name_label)

	var action_row := HBoxContainer.new()
	name_column.add_child(action_row)

	_gem = Panel.new()
	_gem.custom_minimum_size = Vector2(GEM_SIZE, GEM_SIZE)
	_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gem_style = StyleBoxFlat.new()
	_gem_style.bg_color = COLOR_ACTION_SPENT
	_gem_style.border_color = T.NIGHT_500
	_gem_style.set_border_width_all(1)
	_gem_style.set_corner_radius_all(GEM_SIZE / 2)
	_gem.add_theme_stylebox_override("panel", _gem_style)
	action_row.add_child(_gem)

	_action_label = Label.new()
	_action_label.theme_type_variation = UiTheme.LABEL_HINT
	action_row.add_child(_action_label)

	_add_bar(column, &"vida", UiTheme.BAR_HEALTH)
	_add_bar(column, &"vigor", UiTheme.BAR_VIGOR)
	_add_bar(column, &"energia", UiTheme.BAR_ENERGY)

	_intervene_btn = Button.new()
	_intervene_btn.theme_type_variation = UiTheme.BUTTON_SMALL
	_intervene_btn.text = tr("COMBAT.INTERVENE")
	InputGlyph.attach(_intervene_btn, &"student_intervene")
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


func _add_bar(parent: Control, key: StringName, variation: StringName) -> void:
	var bar := HudBar.new(variation)
	parent.add_child(bar)
	_bars[key] = bar


func _set_bar(key: StringName, label_text: String, stat: Stat) -> void:
	(_bars[key] as HudBar).set_value(label_text, stat.current_value, stat.max_value)
