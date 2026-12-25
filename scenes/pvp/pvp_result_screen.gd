extends "res://scenes/common/modal_screen.gd"
## Resultado da partida 1v1 (Story 8.6, UX-DR24): vitória ou derrota, o dado, a
## conta, os pontos antes e depois, a sequência, o que falta para a próxima liga
## e a rolagem do adversário. Só mostra: a conta e a gravação já aconteceram.
## A animação é curta e qualquer botão a pula.

## O jogador pediu para voltar ao menu.
signal leave_requested

const BannerScript := preload("res://scenes/common/diagonal_banner.gd")
## Acima do combate (20) e do dado (23); abaixo dos banners (28).
const LAYER := 26
const ROLL_SECONDS := 0.9
## Faces por segundo enquanto o dado roda.
const FACES_PER_SECOND := 18.0
const COLOR_PANEL := Color("#141a2e")
const COLOR_TEXT := Color("#f2ecdd")
const COLOR_DIM := Color("#9aa0b4")
const COLOR_LOSS := Color("#c9b8ff")

var animating := false
## O banner da promoção, depois que o dado para (some sozinho).
var banner: BannerScript

var _result: Dictionary = {}
var _student_name := ""
var _elapsed := 0.0
var _title: Label
var _subtitle: Label
var _die_name: Label
var _die: Label
var _math: Label
var _points: Label
var _league: Label
var _next: Label
var _rival: Label
var _notice: Label
var _back_button: Button


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.75


## `result` é o de RankedRules.apply_result mais "rival_roll", "rival_sides",
## "counted" e "saved".
func show_result(result: Dictionary, student_name: String) -> void:
	_result = result
	_student_name = student_name
	open()


## O texto do resultado numa linha só (para as fumaças e os testes).
func summary() -> String:
	return " | ".join(PackedStringArray([_title.text, _math.text, _points.text, _notice.text]))


## Para o dado no valor e mostra a conta.
func skip() -> void:
	if not animating:
		return
	animating = false
	set_process(false)
	_die.text = str(_result.roll)
	_set_revealed(true)
	if _result.promoted:
		banner = BannerScript.new()
		add_child(banner)
		var after: RankedState = _result.after
		banner.show_text(tr("RANK.PROMOTION"), tr("RANK.PROMOTED").format({"league": tr(RankedRules.name_key(after.league))}))


func _process(delta: float) -> void:
	if not animating:
		return
	_elapsed += delta
	if _elapsed >= ROLL_SECONDS:
		skip()
		return
	## Só enfeite, sem sorteio: o valor de verdade já veio do host.
	_die.text = str(1 + (int(_elapsed * FACES_PER_SECOND) * 7) % int(_result.sides))


func _on_opened() -> void:
	var won: bool = _result.won
	var after: RankedState = _result.after
	var before: RankedState = _result.before
	_title.text = tr("RANK.RESULT_WIN" if won else "RANK.RESULT_LOSE")
	_title.add_theme_color_override("font_color", COLOR_FOCUS if won else COLOR_LOSS)
	_subtitle.text = tr("PVP.WIN" if won else "PVP.LOSE") if _student_name == "" \
			else tr("RANK.STUDENT_WIN" if won else "RANK.STUDENT_LOSE").format({"name": _student_name})
	_die_name.text = tr("RANK.DIE").format({"sides": _result.sides})
	_math.text = _math_text()
	_points.text = tr("RANK.POINTS_CHANGE").format({"before": before.points, "after": _result.points})
	if _result.promoted:
		_points.text = tr("RANK.POINTS_PROMOTED").format({"before": before.points, "after": _result.points, "left": after.points})
	_league.text = "%s · %s" % [tr("RANK.LEAGUE").format({"league": tr(RankedRules.name_key(after.league))}),
			tr("RANK.STREAK").format({"n": after.streak})]
	_next.text = _next_text(after)
	_rival.text = tr("RANK.RIVAL").format({"sides": _result.rival_sides, "roll": _result.rival_roll})
	_notice.text = ""
	if not _result.counted:
		_notice.text = tr("RANK.LOCAL")
	elif not _result.saved:
		_notice.text = tr("RANK.SAVE_FAILED")
	_notice.visible = _notice.text != ""
	_elapsed = 0.0
	animating = true
	_die.text = "1"
	_set_revealed(false)
	set_process(true)


func _math_text() -> String:
	var args := {"sides": _result.sides, "roll": _result.roll, "n": _result.streak_bonus,
			"total": _result.roll + _result.streak_bonus, "lost": -int(_result.change)}
	if _result.won:
		return tr("RANK.MATH_WIN_ONE" if _result.streak_bonus == 1 else "RANK.MATH_WIN").format(args)
	if _result.change == 0:
		return tr("RANK.MATH_AT_ZERO").format(args)
	return tr("RANK.MATH_FLOOR" if -int(_result.change) < _result.roll else "RANK.MATH_LOSS").format(args)


func _next_text(state: RankedState) -> String:
	var next := RankedRules.next_league(state)
	if next.is_empty():
		return tr("RANK.TOP")
	var missing: Array[String] = []
	if next.points > 0:
		missing.append(tr("RANK.NEED_POINT" if next.points == 1 else "RANK.NEED_POINTS").format({"n": next.points}))
	if next.wins > 0:
		missing.append(tr("RANK.NEED_WIN" if next.wins == 1 else "RANK.NEED_WINS").format({"n": next.wins}))
	## Só acontece com o excedente de uma promoção: falta vencer de novo.
	if missing.is_empty():
		missing.append(tr("RANK.NEED_WIN").format({"n": 1}))
	return tr("RANK.NEXT").format({"league": tr(RankedRules.name_key(next.league)), "missing": tr("RANK.AND").join(missing)})


## Escondido por transparência, para nada pular de lugar quando aparecer.
func _set_revealed(revealed: bool) -> void:
	for label: Label in [_math, _points, _league, _next, _rival, _notice]:
		label.modulate.a = 1.0 if revealed else 0.0


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_FOCUS
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(520, 0)
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	_title = _add_label(column, COLOR_FOCUS, 28)
	_subtitle = _add_label(column, COLOR_TEXT)
	var die_row := HBoxContainer.new()
	die_row.alignment = BoxContainer.ALIGNMENT_CENTER
	die_row.add_theme_constant_override("separation", 10)
	column.add_child(die_row)
	_die_name = _add_label(die_row, COLOR_DIM)
	_die_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	var box := PanelContainer.new()
	var die_style := StyleBoxFlat.new()
	die_style.bg_color = Color("#232c4a")
	die_style.border_color = COLOR_TEXT
	die_style.set_border_width_all(2)
	die_style.set_corner_radius_all(8)
	box.add_theme_stylebox_override("panel", die_style)
	box.custom_minimum_size = Vector2(64, 48)
	die_row.add_child(box)
	_die = _add_label(box, COLOR_TEXT, 28)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "DejaVu Sans Mono", "monospace"])
	_die.add_theme_font_override("font", mono)
	_math = _add_label(column, COLOR_TEXT)
	_points = _add_label(column, COLOR_TEXT, 20)
	_league = _add_label(column, COLOR_TEXT)
	_next = _add_label(column, COLOR_TEXT)
	_rival = _add_label(column, COLOR_DIM, 12)
	_notice = _add_label(column, COLOR_FOCUS)
	_back_button = make_button(tr("PVP.BACK"))
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(_on_cancel)
	column.add_child(_back_button)
	link_focus([_back_button] as Array[Control])


func _add_label(parent: Node, color: Color, size: int = 0) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_color_override("font_color", color)
	if size > 0:
		label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _first_focus() -> Control:
	return _back_button


## Não fecha sozinha: quem a criou encerra a conexão e troca de cena.
func _on_cancel() -> void:
	leave_requested.emit()


## Durante a animação, o primeiro aperto de qualquer botão só a pula: não chega
## a apertar o "Voltar".
func _handle_input(event: InputEvent) -> bool:
	if not animating or not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventMouseButton:
		if (event as InputEventMouseButton).button_index > MOUSE_BUTTON_MIDDLE:
			return false
	elif not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return false
	skip()
	return true
