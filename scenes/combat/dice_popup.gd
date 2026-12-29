class_name DicePopup
extends CanvasLayer
## Popup do dado (Story 1.6 e 9.5, UX-DR9) e o histórico das rolagens.
##
## Camada 23 (UI Layer Map da arquitetura). Montado em código, como o resto da
## HUD do combate. O d20 gira, assenta e mostra a conta; o popup não pausa o
## combate: uma rolagem nova substitui a atual, e o histórico guarda as
## últimas 20 (quem as mostra é o log do combate).

const LAYER := 23
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const DiceFace := preload("res://scenes/combat/hud/dice_face.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")
## Cores da DESIGN.md: texto text-light, crit-success, crit-fail.
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_NATURAL_20 := T.CRIT_SUCCESS
const COLOR_NATURAL_1 := T.CRIT_FAIL
## Quanto tempo o popup fica na tela antes de sumir (o giro está dentro).
const SHOW_SECONDS := 1.5
const FADE_SECONDS := 0.3
## Cabe entre os painéis das laterais na base 640x360.
const POPUP_WIDTH := 232

signal history_changed
## O dado pediu um som (Story 9.7). Sinal, e não a chamada direta, porque uma
## fumaça compila este arquivo antes de os autoloads existirem; quem ouve é o Sfx.
signal sound_requested(event: StringName)

var history: Array[String] = []

var _popup: PanelContainer
var _die_attacker: DiceFace
var _die_defender: DiceFace
var _math: Label
var _tag: Label
var _flash: ColorRect
var _tween: Tween
var _effect_tween: Tween
var _top := HudLayout.POPUP_TOP
## Com a janela de reação aberta: só a conta, no alto do miolo.
var _compact := false
var _dice_row: HBoxContainer
var _last_flash_msec := -Timing.FLASH_MIN_INTERVAL_MSEC
## A luta acabou (release): some de vez quando o popup terminar de mostrar.
var _released := false
## A rolagem na tela, para o som do resultado sair quando o dado assenta.
var _roll: Dictionary = {}


func _init() -> void:
	layer = LAYER
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	root.add_child(_flash)

	_popup = PanelContainer.new()
	_popup.theme_type_variation = UiTheme.PANEL_SCREEN
	_popup.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_popup.custom_minimum_size = Vector2(POPUP_WIDTH, 0)
	## Nada do popup recebe clique: a grade embaixo continua jogável.
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.visible = false
	root.add_child(_popup)
	## O texto quebra depois do primeiro arranjo: a altura volta a encolher.
	_popup.minimum_size_changed.connect(func() -> void: _popup.offset_bottom = _popup.offset_top)
	_place(Vector2.ZERO)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(column)
	## Os dados em cima, com o aviso do natural entre eles; a conta embaixo, na
	## largura toda.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_dice_row = row
	_die_attacker = DiceFace.new()
	row.add_child(_die_attacker)
	_tag = Label.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.visible = false
	row.add_child(_tag)
	_die_defender = DiceFace.new()
	row.add_child(_die_defender)
	_math = Label.new()
	_math.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_math.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_math.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_math.custom_minimum_size = Vector2(POPUP_WIDTH - 24, 0)
	## A conta longa (dois nomes e vários termos) cabe acima do menu.
	_math.add_theme_font_size_override("font_size", T.FONT_LABEL)
	column.add_child(_math)


func _place(shake: Vector2) -> void:
	_popup.offset_left = -POPUP_WIDTH / 2.0 + shake.x
	_popup.offset_right = POPUP_WIDTH / 2.0 + shake.x
	var top := HudLayout.TURN_TOP if _compact else _top
	_popup.offset_top = top + shake.y
	_popup.offset_bottom = top + shake.y


## Distância do popup ao topo (fora do combate ele sobe, para não cobrir o
## diálogo).
func set_top(top: float) -> void:
	_top = top
	_place(Vector2.ZERO)


## Encolhe para os cartões da reação caberem embaixo sem a grade escurecer.
func set_compact(compact: bool) -> void:
	_compact = compact
	_dice_row.visible = not compact
	_place(Vector2.ZERO)


## Mostra uma rolagem: o d20 (os dois no teste oposto), a conta e a marca do
## natural. Guarda o texto no histórico.
func show_roll(roll: Dictionary, seconds: float = SHOW_SECONDS) -> void:
	var text := RollText.format(roll)
	RollText.push_history(history, text)

	var natural: int = roll.get("natural", 0)
	var kind: StringName = roll.get("kind", &"")
	var color := natural_color(natural)
	## No 1d100 do ovo (Story 5.3) e do Pergaminho (7.4) não há crítico: ouro só
	## quando o prêmio veio.
	var percent: bool = kind in [&"egg_drop", &"scroll_drop"]
	if percent:
		color = COLOR_NATURAL_20 if roll.get("outcome") in [&"egg", &"scroll"] else COLOR_TEXT
	_die_attacker.setup(natural, color)
	_roll = roll
	sound_requested.emit(&"dado")
	var against: Dictionary = roll.get("against", {})
	var opposed: bool = kind == &"opposed"
	_die_defender.visible = opposed
	if opposed:
		var other: int = against.get("natural", 0)
		_die_defender.setup(other, natural_color(other))
	_math.text = text
	_show_tag(0 if percent else natural)

	_popup.visible = true
	_popup.modulate.a = 1.0
	_place(Vector2.ZERO)
	_kill(_tween)
	_kill(_effect_tween)
	_flash.visible = false
	var spin := minf(Timing.DIE_SPIN_SECONDS, seconds * 0.6)
	_tween = create_tween()
	_spin(0.0)
	_tween.tween_method(_spin, 0.0, spin, spin)
	_tween.tween_callback(_settle)
	if not percent and (CombatRules.is_critical(natural) or CombatRules.is_fumble(natural)):
		if CombatRules.is_critical(natural):
			_tween.tween_interval(Timing.CRIT_STOP_SECONDS)
		_tween.tween_callback(_punch.bind(natural))
	_tween.tween_interval(maxf(0.0, seconds - spin))
	_tween.tween_property(_popup, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_on_faded)
	history_changed.emit()


## O natural também por escrito, além da cor e da forma do dado.
func _show_tag(natural: int) -> void:
	var key := ""
	if CombatRules.is_critical(natural):
		key = "COMBAT.HUD.NAT20"
	elif CombatRules.is_fumble(natural):
		key = "COMBAT.HUD.NAT1"
	_tag.visible = key != ""
	if key != "":
		_tag.text = tr(key)
		_tag.add_theme_color_override("font_color", natural_color(natural))


func _spin(time: float) -> void:
	_die_attacker.spin(time)
	_die_defender.spin(time)


func _settle() -> void:
	_die_attacker.settle()
	_die_defender.settle()
	var event := result_sound(_roll)
	if event != &"":
		sound_requested.emit(event)


## O som do resultado (Story 9.7): o natural 20 e o 1 falam mais alto que o
## acerto e o erro; iniciativa e fuga só têm o dado.
static func result_sound(roll: Dictionary) -> StringName:
	var natural: int = roll.get("natural", 0)
	var kind: StringName = roll.get("kind", &"")
	if not kind in [&"egg_drop", &"scroll_drop", &"trial_points"]:
		if CombatRules.is_critical(natural):
			return &"critico"
		if CombatRules.is_fumble(natural):
			return &"falha_critica"
	match roll.get("outcome", &""):
		&"hit", &"no_dodges", &"auto_hit", &"defense_fumble", &"egg", &"scroll":
			return &"acerto"
		&"critical":
			return &"critico"
		&"fumble":
			return &"falha_critica"
		&"miss", &"perfect_block", &"nullified":
			return &"erro"
	return &""


## Flash curto e único (nunca em sequência) e, no 20, um tremor leve do popup.
func _punch(natural: int) -> void:
	_effect_tween = create_tween().set_parallel(true)
	var now := Time.get_ticks_msec()
	if now - _last_flash_msec >= Timing.FLASH_MIN_INTERVAL_MSEC:
		_last_flash_msec = now
		_flash.color = Color(natural_color(natural), Timing.FLASH_ALPHA)
		_flash.visible = true
		_effect_tween.tween_property(_flash, "color:a", 0.0, Timing.FLASH_SECONDS)
		_effect_tween.tween_callback(_flash.hide).set_delay(Timing.FLASH_SECONDS)
	if CombatRules.is_critical(natural):
		_effect_tween.tween_method(_shake, 0.0, 1.0, Timing.SHAKE_SECONDS)
	else:
		_effect_tween.tween_interval(0.01)


func _shake(part: float) -> void:
	var push := Timing.SHAKE_PIXELS * (1.0 - part)
	_place(Vector2(push if int(part * 8.0) % 2 == 0 else -push, 0.0).round())


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _on_faded() -> void:
	_popup.visible = false
	if _released:
		queue_free()


## A luta acabou: o popup termina de mostrar a última rolagem antes de sair da
## árvore.
func release() -> void:
	_released = true
	if not _popup.visible:
		queue_free()


## Cor do d20 pelo natural (o texto também diz "crítico"/"falha crítica").
static func natural_color(natural: int) -> Color:
	if CombatRules.is_critical(natural):
		return COLOR_NATURAL_20
	if CombatRules.is_fumble(natural):
		return COLOR_NATURAL_1
	return COLOR_TEXT


# --- API de teste ---

func popup_rect() -> Rect2:
	return _popup.get_global_rect()


func is_showing() -> bool:
	return _popup.visible
