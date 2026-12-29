class_name DicePopup
extends CanvasLayer
## Popup do dado (Story 1.6 e 9.5, UX-DR9) e o histórico das rolagens.
##
## Camada 23 (UI Layer Map da arquitetura). Montado em código, como o resto da
## HUD do combate. O d20 gira, assenta e mostra a conta; o popup não pausa o
## combate: a rolagem nova espera na fila até a atual ser lida pelo tempo do
## ritmo (Story 9.12), e o histórico guarda as últimas 20 (quem as mostra é o
## log do combate).

const LAYER := 23
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const DiceFace := preload("res://scenes/combat/hud/dice_face.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")
const State := preload("res://common/access_state.gd")
## Cores da DESIGN.md: texto text-light, crit-success, crit-fail. As dos naturais
## são as de quem não usa modo de daltonismo (ver natural_color).
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_NATURAL_20 := T.CRIT_SUCCESS
const COLOR_NATURAL_1 := T.CRIT_FAIL
## Quanto a luta espera por rolagem de ovo sem aluno (o popup segue o ritmo).
const SHOW_SECONDS := 1.5
## Teto da fila: cabe a área contra o time todo; acima disso a mais antiga fica
## só no histórico.
const MAX_QUEUE := 12
## Sozinho, a fila só acelera quando passa disto (a área contra o time todo
## ainda é lida no tempo inteiro).
const BACKLOG := 6
const FADE_SECONDS := 0.3
## Cabe entre os painéis das laterais na base 640x360.
const POPUP_WIDTH := 232
## Largura menor, quando a normal não acha lugar livre.
const POPUP_NARROW := 176
## Largura do aviso do natural com o popup deitado.
const STRIP_TAG_WIDTH := 60.0
## Passo da procura por um lugar livre.
const PLACE_STEP := 6.0

signal history_changed
## O dado pediu um som (Story 9.7). Sinal, e não a chamada direta, porque uma
## fumaça compila este arquivo antes de os autoloads existirem; quem ouve é o Sfx.
signal sound_requested(event: StringName)

var history: Array[String] = []
## Número da última rolagem recebida e da última cujo dado já assentou: os
## números sobre a criatura esperam o dado da rolagem deles.
var latest_seq := 0
var settled_seq := 0
## PvP: a apresentação acelera para alcançar o que o host já resolveu.
var catch_up := false
var _queue: Array[Dictionary] = []
var _holding := false
var _hold_left := 0.0
var _spin_left := 0.0
var _seq := 0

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
var _dice_row: BoxContainer
var _column: BoxContainer
## Deitado (dados à esquerda, conta à direita): quando em pé não há lugar livre.
var _strip := false
var _last_flash_msec := -Timing.FLASH_MIN_INTERVAL_MSEC
## A luta acabou (release): some de vez quando o popup terminar de mostrar.
var _released := false
## A rolagem na tela, para o som do resultado sair quando o dado assenta.
var _roll: Dictionary = {}
## `func(roll) -> {"focus": Array[Rect2], "hud": Array[Rect2]}`: o que o popup
## não deve cobrir (quem age, o alvo, o cursor) e as peças da HUD. Vazio fora do
## combate: o popup fica no alto, ao centro.
var avoid := Callable()
var _width := POPUP_WIDTH
## Canto de cima da posição escolhida, sem o tremor.
var _spot := Vector2.ZERO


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
	_popup.minimum_size_changed.connect(_popup.reset_size)
	_place(Vector2.ZERO)

	## No texto grande a conta usa a letra alta sem alargar: o miolo é estreito.
	_popup.theme = State.narrow_theme
	var column := BoxContainer.new()
	column.vertical = true
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(column)
	_column = column
	## Os dados em cima, com o aviso do natural entre eles; a conta embaixo, na
	## largura toda.
	var row := BoxContainer.new()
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
	set_process(false)


func _place(shake: Vector2) -> void:
	_popup.offset_left = _spot.x + shake.x
	_popup.offset_right = _spot.x + _width + shake.x
	_popup.offset_top = _spot.y + shake.y
	_popup.offset_bottom = _spot.y + shake.y


## O lugar de sempre: ao centro, no alto (ou na linha do turno, compacto). O x
## conta a partir do meio da tela, onde o popup está ancorado.
func _default_spot() -> Vector2:
	return Vector2(-_width / 2.0, HudLayout.TURN_TOP if _compact else _top)


func _set_shape(width: int, strip: bool, plain: bool, bare: bool) -> void:
	_math.visible = not bare
	## Deitado, o aviso do natural quebra em duas linhas e sobra largura à conta.
	_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if strip else TextServer.AUTOWRAP_OFF
	_tag.custom_minimum_size.x = STRIP_TAG_WIDTH if strip else 0.0
	if plain and State.plain_font != null:
		_math.add_theme_font_override("font", State.plain_font)
	else:
		_math.remove_theme_font_override("font")
	_width = width
	_strip = strip
	_column.vertical = not strip
	_dice_row.vertical = strip
	_math.size_flags_horizontal = Control.SIZE_EXPAND_FILL if strip else Control.SIZE_FILL
	_math.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_popup.custom_minimum_size.x = width
	_math.custom_minimum_size.x = _math_width()
	_popup.reset_size()


func _math_width() -> float:
	var free := _width - 24.0
	if _strip and _dice_row.visible:
		free -= _dice_row.get_combined_minimum_size().x + _column.get_theme_constant("separation")
	return free


## As formas do popup, da preferida à última saída: [largura, deitado, letra de
## sempre, sem a conta]. A letra de sempre só entra com o texto maior, quando nem
## deitado há lugar. Sem lugar nenhum para a conta, ficam o dado e o aviso: ela
## está no log.
func _shapes() -> Array:
	var shapes := [[POPUP_WIDTH, false, false, false], [POPUP_NARROW, false, false, false],
			[POPUP_WIDTH, true, false, false], [POPUP_NARROW, true, false, false]]
	if State.text_size != State.TextSize.NORMAL:
		shapes.append_array([[POPUP_WIDTH, false, true, false], [POPUP_NARROW, false, true, false], [POPUP_WIDTH, true, true, false]])
	## Na janela de reação os dados já saíram: a conta é tudo o que há.
	if _dice_row.visible:
		shapes.append([POPUP_NARROW, false, false, true])
	return shapes


## Escolhe onde abrir: o lugar livre mais perto do de sempre, primeiro em pé,
## depois estreito e por fim deitado. Sem nenhum livre, vale o que menos cobre
## (quem age e o alvo pesam muito mais que a HUD).
func relocate() -> void:
	_set_shape(POPUP_WIDTH, false, false, false)
	_spot = _default_spot()
	if avoid.is_valid() and is_inside_tree():
		var zones: Dictionary = avoid.call(_roll)
		var best := {}
		for shape: Array in _shapes():
			_set_shape(shape[0], shape[1], shape[2], shape[3])
			var found := _best_spot(zones)
			if best.is_empty() or found["cost"] < best["cost"]:
				best = found
				best["shape"] = shape
			if best["cost"] <= 0.0:
				break
		_set_shape(best["shape"][0], best["shape"][1], best["shape"][2], best["shape"][3])
		_spot = best["spot"]
	_place(Vector2.ZERO)


func _best_spot(zones: Dictionary) -> Dictionary:
	var screen := get_viewport().get_visible_rect().size
	var size := Vector2(_width, _popup_height())
	var preferred := Vector2(screen.x / 2.0, 0) + _default_spot()
	var xs: Array[float] = [preferred.x, float(T.SAFE_MARGIN), screen.x - T.SAFE_MARGIN - size.x]
	var x := float(T.SAFE_MARGIN)
	while x < screen.x - T.SAFE_MARGIN - size.x:
		xs.append(x)
		x += PLACE_STEP * 4.0
	var ys: Array[float] = [preferred.y]
	var y := 2.0
	while y <= screen.y - size.y - 2.0:
		ys.append(y)
		y += PLACE_STEP
	## Encostado nas peças: a fresta justa não cai no passo da procura.
	for zone: Rect2 in zones.get("focus", []) + zones.get("hud", []):
		ys.append(zone.end.y + 1.0)
		ys.append(zone.position.y - size.y - 1.0)
		xs.append(zone.end.x + 1.0)
		xs.append(zone.position.x - size.x - 1.0)
	xs = xs.filter(func(v: float) -> bool: return v >= 0.0 and v <= screen.x - size.x)
	ys = ys.filter(func(v: float) -> bool: return v >= 0.0 and v <= screen.y - size.y)
	var best := preferred
	var best_cost := INF
	var best_far := INF
	for left in xs:
		for top in ys:
			var cost := _cost(Rect2(left, top, size.x, size.y), zones)
			var far := preferred.distance_squared_to(Vector2(left, top))
			if cost < best_cost or cost == best_cost and far < best_far:
				best_cost = cost
				best_far = far
				best = Vector2(left, top)
	return {"spot": best - Vector2(screen.x / 2.0, 0), "cost": best_cost}


static func _cost(rect: Rect2, zones: Dictionary) -> float:
	var total := 0.0
	for zone: Rect2 in zones.get("focus", []):
		total += rect.intersection(zone).get_area() * 1000.0
	for zone: Rect2 in zones.get("hud", []):
		total += rect.intersection(zone).get_area()
	return total


## A altura sai da conta, e não do arranjo, que só se refaz no quadro seguinte.
func _popup_height() -> float:
	var font := _math.get_theme_font("font")
	var size := _math.get_theme_font_size("font_size")
	var text := font.get_multiline_string_size(_math.text, HORIZONTAL_ALIGNMENT_CENTER, _math_width(), size)
	var lines := maxf(1.0, roundf(text.y / font.get_height(size)))
	var math := lines * (ceilf(font.get_height(size)) + _math.get_theme_constant("line_spacing"))
	var frame := _popup.get_theme_stylebox("panel").get_minimum_size().y
	if not _math.visible:
		return _dice_row.get_combined_minimum_size().y + frame
	if not _dice_row.visible:
		return math + frame
	var dice := _dice_row.get_combined_minimum_size().y
	return frame + (maxf(dice, math) if _strip else dice + _column.get_theme_constant("separation") + math)


## Conta o tempo de leitura. A câmera anda e a altura da conta só se sabe depois
## do arranjo: se o popup passar a cobrir alguém, ou ficar mais alto, procura
## outro lugar.
func _process(delta: float) -> void:
	if _holding:
		## Quem espera o dado não depende da animação: conta o mesmo tempo dela.
		_spin_left -= delta
		if _spin_left <= 0.0:
			settled_seq = maxi(settled_seq, _seq)
		_hold_left -= delta
		if _hold_left <= 0.0:
			_advance()
	if not _popup.visible:
		set_process(false)
		return
	if not avoid.is_valid():
		return
	var zones: Dictionary = avoid.call(_roll)
	var current := Rect2(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 0) + _spot, Vector2(_width, _popup_height()))
	if _cost(current, zones) > 0.0:
		relocate()


## Distância do popup ao topo (fora do combate ele sobe, para não cobrir o
## diálogo).
func set_top(top: float) -> void:
	_top = top
	relocate()


## Encolhe para os cartões da reação caberem embaixo sem a grade escurecer.
func set_compact(compact: bool) -> void:
	_compact = compact
	_dice_row.visible = not compact
	_popup.reset_size()
	relocate()


## Recebe uma rolagem: vai para o histórico na hora e para a tela quando a
## anterior tiver sido lida. `seconds` negativo = giro do dado + leitura do
## ritmo; senão é o tempo total.
func show_roll(roll: Dictionary, seconds: float = -1.0) -> void:
	RollText.push_history(history, RollText.format(roll))
	history_changed.emit()
	latest_seq += 1
	var entry := {"roll": roll, "seconds": seconds, "seq": latest_seq}
	if not _holding:
		_present(entry)
		return
	_queue.append(entry)
	if _queue.size() > MAX_QUEUE:
		_queue.pop_front()
	if _backlogged():
		## O dado da tela ainda assenta antes de sair.
		_hold_left = minf(_hold_left, maxf(0.0, _spin_left) + Timing.read_seconds() * Timing.CATCH_UP_FACTOR)


func _backlogged() -> bool:
	return _queue.size() > (1 if catch_up else BACKLOG)


## Há uma rolagem sendo lida (ou na fila).
func is_busy() -> bool:
	return _holding


## Quanto falta para a rolagem da tela acabar de ser lida.
func time_left() -> float:
	return _hold_left if _holding else 0.0


## Confirmar ou clicar: o dado assenta e a fila anda uma rolagem.
func skip() -> void:
	if not _holding:
		return
	if settled_seq < _seq:
		_kill(_tween)
		_settle()
	_advance()


## O jogador agiu: o que estava para ser visto já foi (fica no log).
func hurry() -> void:
	_queue.clear()
	skip()
	settled_seq = latest_seq


## A janela de reação abre com a rolagem mais nova, nunca com uma antiga.
func jump_to_latest() -> void:
	if _queue.is_empty():
		return
	var last: Dictionary = _queue.pop_back()
	_queue.clear()
	settled_seq = last.seq - 1
	_present(last)


func _advance() -> void:
	settled_seq = maxi(settled_seq, _seq)
	_holding = false
	if not _queue.is_empty():
		_present(_queue.pop_front())
		return
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_property(_popup, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_on_faded)


## Mostra a rolagem: o d20 (os dois no teste oposto), a conta e a marca do
## natural.
func _present(entry: Dictionary) -> void:
	var roll: Dictionary = entry.roll
	_seq = entry.seq
	var text := RollText.format(roll)

	var natural: int = roll.get("natural", 0)
	var kind: StringName = roll.get("kind", &"")
	var color := natural_color(natural)
	## No 1d100 do ovo (Story 5.3) e do Pergaminho (7.4) não há crítico: ouro só
	## quando o prêmio veio.
	var percent: bool = kind in [&"egg_drop", &"scroll_drop"]
	if percent:
		color = State.color(&"crit") if roll.get("outcome") in [&"egg", &"scroll"] else COLOR_TEXT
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
	_popup.reset_size()
	relocate()
	_kill(_tween)
	_kill(_effect_tween)
	_flash.visible = false
	var spin := Timing.DIE_SPIN_SECONDS * State.dice_factor()
	if State.dice_speed == State.DiceSpeed.INSTANT:
		spin = 0.0
	var seconds: float = entry.seconds
	if seconds < 0.0:
		var read := Timing.read_seconds()
		if kind == &"initiative":
			read *= Timing.INITIATIVE_READ_FACTOR
		if _backlogged():
			read *= Timing.CATCH_UP_FACTOR
		seconds = spin + read
	else:
		seconds *= State.dice_factor()
		spin = minf(spin, seconds * 0.6)
	_holding = true
	_hold_left = seconds
	_spin_left = spin
	set_process(true)
	_tween = create_tween()
	if spin > 0.0:
		_spin(0.0)
		_tween.tween_method(_spin, 0.0, spin, spin)
		_tween.tween_callback(_settle)
	else:
		_settle()
	## Reduzir efeitos: sem parada, flash nem tremor; o texto e o som ficam.
	if not State.reduce_effects and not percent and (CombatRules.is_critical(natural) or CombatRules.is_fumble(natural)):
		if CombatRules.is_critical(natural):
			_tween.tween_interval(Timing.CRIT_STOP_SECONDS)
		_tween.tween_callback(_punch.bind(natural))
	## Tween sem passo nenhum é erro do motor (dado instantâneo e sem natural).
	_tween.tween_interval(0.01)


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
	settled_seq = maxi(settled_seq, _seq)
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
## árvore. Com fila (luta sem aluno, que resolve o turno inimigo de uma vez), vai
## direto à decisiva; com aluno a fila já passou antes do fim.
func release() -> void:
	_released = true
	jump_to_latest()
	if not _popup.visible:
		queue_free()


## Cor do d20 pelo natural (o texto também diz "crítico"/"falha crítica").
static func natural_color(natural: int) -> Color:
	if CombatRules.is_critical(natural):
		return State.color(&"crit")
	if CombatRules.is_fumble(natural):
		return State.color(&"fumble")
	return COLOR_TEXT


# --- API de teste ---

func popup_rect() -> Rect2:
	return _popup.get_global_rect()


func is_showing() -> bool:
	return _popup.visible
