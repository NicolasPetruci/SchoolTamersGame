class_name DicePopup
extends CanvasLayer
## Popup do dado e log de rolagens do combate (Story 1.6, NFR7).
##
## Camada 23 (UI Layer Map da arquitetura). Montado em código, como o resto
## da HUD do combate. Visual provisório: o d20 em pixel art, o giro e a
## velocidade do dado são do Epic 9. O popup não pausa o combate: uma
## rolagem nova substitui a atual, e o log guarda as últimas 20.

const LAYER := 23
## Cores da DESIGN.md: fundo night-900, texto text-light, crit-success, crit-fail.
const COLOR_BG := Color("#141a2e")
const COLOR_TEXT := Color("#f2ecdd")
const COLOR_NATURAL_20 := Color("#ffe066")
const COLOR_NATURAL_1 := Color("#8b5cf6")
## Quanto tempo o popup fica na tela antes de sumir.
const SHOW_SECONDS := 1.5
const FADE_SECONDS := 0.3
const DIE_FONT_SIZE := 24
## Botão do log no canto de baixo (distância do pé da tela) e o painel logo
## acima dele.
const TOGGLE_TOP := -44
const LOG_GAP := 8
const LOG_HEIGHT := 360

var history: Array[String] = []

var _popup: PanelContainer
var _die_attacker: Label
var _die_defender: Label
var _math: Label
var _log_panel: PanelContainer
var _log_label: Label
var _toggle: Button
var _tween: Tween
## A luta acabou (release): some de vez quando o popup terminar de mostrar.
var _released := false


func _init() -> void:
	layer = LAYER
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", _panel_style())
	_popup.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_popup.offset_left = -260
	_popup.offset_right = 260
	_popup.offset_top = 80
	_popup.custom_minimum_size = Vector2(520, 0)
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.visible = false
	root.add_child(_popup)

	var row := HBoxContainer.new()
	## Nada do popup recebe clique: a grade embaixo continua jogável.
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	_popup.add_child(row)
	_die_attacker = _die_label()
	row.add_child(_die_attacker)
	_math = Label.new()
	_math.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_math.autowrap_mode = TextServer.AUTOWRAP_WORD
	_math.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_math.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(_math)
	_die_defender = _die_label()
	row.add_child(_die_defender)

	## O painel termina ACIMA do botão: antes ia até o pé da tela, cobria o
	## botão e o clique para fechar caía no painel (o log não minimizava).
	_log_panel = PanelContainer.new()
	_log_panel.add_theme_stylebox_override("panel", _panel_style())
	_log_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_log_panel.offset_left = 12
	_log_panel.offset_top = TOGGLE_TOP - LOG_GAP - LOG_HEIGHT
	_log_panel.offset_bottom = TOGGLE_TOP - LOG_GAP
	_log_panel.custom_minimum_size = Vector2(520, LOG_HEIGHT)
	_log_panel.visible = false
	root.add_child(_log_panel)

	## Depois do painel: fica por cima, sempre clicável.
	_toggle = Button.new()
	_toggle.text = tr("ROLL_LOG.TOGGLE")
	_toggle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toggle.offset_left = 12
	_toggle.offset_top = TOGGLE_TOP
	_toggle.offset_bottom = -12
	_toggle.pressed.connect(toggle_log)
	root.add_child(_toggle)
	var box := VBoxContainer.new()
	_log_panel.add_child(box)
	var title := Label.new()
	title.text = tr("ROLL_LOG.TITLE")
	title.add_theme_color_override("font_color", COLOR_NATURAL_20)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_log_label = Label.new()
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_log_label.custom_minimum_size = Vector2(480, 0)
	_log_label.add_theme_color_override("font_color", COLOR_TEXT)
	scroll.add_child(_log_label)


## Distância do popup ao topo (fora do combate ele sobe, para não cobrir o
## diálogo).
func set_top(top: float) -> void:
	_popup.offset_top = top


## Mostra uma rolagem: o d20 (os dois no teste oposto), a conta e a cor do
## natural. Guarda o texto no log.
func show_roll(roll: Dictionary, seconds: float = SHOW_SECONDS) -> void:
	var text := RollText.format(roll)
	RollText.push_history(history, text)
	_log_label.text = "\n".join(history)

	_set_die(_die_attacker, roll.get("natural", 0))
	## No 1d100 do ovo (Story 5.3) e do Pergaminho (7.4) não há crítico: ouro só
	## quando o prêmio veio.
	if roll.get("kind", &"") in [&"egg_drop", &"scroll_drop"]:
		var prize: bool = roll.get("outcome") in [&"egg", &"scroll"]
		_die_attacker.add_theme_color_override("font_color", COLOR_NATURAL_20 if prize else COLOR_TEXT)
	var against: Dictionary = roll.get("against", {})
	var opposed: bool = roll.get("kind", &"") == &"opposed"
	_die_defender.visible = opposed
	if opposed:
		_set_die(_die_defender, against.get("natural", 0))
	_math.text = text

	_popup.visible = true
	_popup.modulate.a = 1.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(seconds)
	_tween.tween_property(_popup, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_on_faded)


func _on_faded() -> void:
	_popup.visible = false
	if _released:
		queue_free()


## A luta acabou: o log some e o popup termina de mostrar a última rolagem
## antes de sair da árvore.
func release() -> void:
	_released = true
	_log_panel.visible = false
	_toggle.visible = false
	if not _popup.visible:
		queue_free()


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible


## Cor do d20 pelo natural (o texto também diz "crítico"/"falha crítica").
static func natural_color(natural: int) -> Color:
	if CombatRules.is_critical(natural):
		return COLOR_NATURAL_20
	if CombatRules.is_fumble(natural):
		return COLOR_NATURAL_1
	return COLOR_TEXT


func _set_die(label: Label, natural: int) -> void:
	label.text = str(natural)
	label.add_theme_color_override("font_color", natural_color(natural))


func _die_label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Número do d20 em fonte mono (DESIGN.md: "Dado: 24px, mono").
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "DejaVu Sans Mono", "monospace"])
	label.add_theme_font_override("font", mono)
	label.add_theme_font_size_override("font_size", DIE_FONT_SIZE)
	label.custom_minimum_size = Vector2(44, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BG
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	return style
