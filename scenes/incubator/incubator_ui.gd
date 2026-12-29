extends CanvasLayer
## Tela da incubadora (Story 3.2, FR28, UX "Incubadora" e "Nascimento de ovo").
## Passos: LIST (os ovos e os dias) → INCUBATOR (as 11 incubadoras: alugar,
## pôr o ovo, tirar) e, com o ovo pronto, HATCHING (a casca racha em 3 tempos
## e o banner "OVO CHOCOU!") → NAME (o nome da criatura). A regra fica no
## Hatchery; esta tela só mostra e encaminha. Story 3.3: depois de pôr o ovo,
## ADORNMENT (o adorno opcional da bolsa que serve no ovo) → contagem.
##
## Foco e entrada seguem o guia do project-context: foco guardado e devolvido,
## anel só entre os controles do passo, mouse = foco (sem tirar o foco do campo
## do nome), ui_cancel volta um passo e fecha na lista, grupo
## blocks_player_movement enquanto aberta, largura relida a cada abertura.

enum Step { LIST, INCUBATOR, HATCHING, NAME, ADORNMENT }

const Loc := preload("res://common/loc.gd")
const ScreenKeyboard := preload("res://scenes/ui/screen_keyboard.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const BigText := preload("res://scenes/common/big_text.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const WarningServiceScript := preload("res://systems/calendar/warning_service.gd")

## Camada das telas do mapa (tabela do project-context: Caderno 12).
const LAYER := 12
## Banners (tabela do project-context: 28).
const BANNER_LAYER := 28
const BANNER_SECONDS := 1.2
const CRACK_STEPS := 3
## Altura da janela que sobra para o título, a mensagem e os botões de baixo.
const LIST_REST := 76.0
const CRACK_SECONDS := 0.35
const COLOR_BACKGROUND := T.NIGHT_900
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_MUTED := T.MUTED
const COLOR_FOCUS := T.STAR_GOLD
const WIDTH_FRACTION := 0.75
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"

## false no teste: o nascimento pula a animação (rachadura e espera do banner).
var animate := true
## Tempos da rachadura e do banner (o teste encurta para rodar o caminho animado).
var crack_seconds := CRACK_SECONDS
var banner_seconds := BANNER_SECONDS

var step: Step = Step.LIST
var creature_name: String = ""

var _data: PlayerData
var _egg: EggState
var _open := false
var _built := false
var _previous_focus: Control
var _banner_shown := false
var _panel: PanelContainer
var _title: Label
var _message: Label
var _rows_box: VBoxContainer
var _scroll: ScrollContainer
var _egg_art: EggArt
var _name_box: VBoxContainer
var _name_edit: LineEdit
var _confirm: Button
var _remove: Button
var _adorn: Button
## Para onde o Esc do passo do adorno volta: LIST depois de pôr o ovo (mantém
## o "N dias"), INCUBATOR quando veio do botão "Adorno" (revisão da 3.3).
var _adorn_return: Step = Step.LIST
var _back: Button
var _banner: CanvasLayer
var _banner_label: Label
## A animação do nascimento e o sumiço do banner: mortos ao fechar/reabrir,
## senão o banner aparecia por cima do combate (revisão da 3.2).
var _hatch_tween: Tween
var _banner_tween: Tween
## Ganchos de quem tem a tela (a cena do primeiro nascimento, Story 10.1).
## func(egg, resume: Callable) -> bool: true se vai chamar `resume` depois.
var before_hatching := Callable()
## func(egg, creature): o nascimento acabou, já com nome.
var after_hatching := Callable()


## A casca desenhada (sem arte ainda): um ovo com 0 a 3 rachaduras.
class EggArt extends Control:
	## Ampliação inteira do ícone do ovo (Story 9.6).
	const SCALE := 3
	var texture: Texture2D:
		set(value):
			texture = value
			queue_redraw()
	var cracks := 0:
		set(value):
			cracks = value
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if texture != null:
			var side := texture.get_size() * SCALE
			draw_texture_rect(texture, Rect2((c - side * 0.5).floor(), side), false)
		var lines := [
			[Vector2(-14, -6), Vector2(-4, 2), Vector2(4, -6)],
			[Vector2(4, -6), Vector2(12, 4), Vector2(20, -2)],
			[Vector2(-20, 8), Vector2(-8, 14), Vector2(2, 6)],
		]
		for i in mini(cracks, lines.size()):
			var line := PackedVector2Array()
			for p in lines[i]:
				line.append(c + p)
			## Traço escuro com o miolo claro: a rachadura aparece em casca de qualquer cor.
			draw_polyline(line, T.INK, 3.0)
			draw_polyline(line, T.TEXT_LIGHT, 1.0)


func _ready() -> void:
	layer = LAYER
	if not _built:
		_build_ui()
	visible = _open


# --- Abrir e fechar ---

func open(data: PlayerData) -> void:
	if not _built:
		_build_ui()
	_data = data
	if _data != null:
		Hatchery.ensure_state(_data)
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not _panel.is_ancestor_of(owner_focus) and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_stop_hatching()
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	_message.text = ""
	_go(Step.LIST)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_stop_hatching()
	step = Step.LIST
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null


func is_open() -> bool:
	return _open


# --- API (UI e teste) ---

func rows() -> Array[Button]:
	var buttons: Array[Button] = []
	if _rows_box != null:
		for child in _rows_box.get_children():
			if child is Button and not child.is_queued_for_deletion():
				buttons.append(child)
	return buttons


func is_choosing_incubator() -> bool:
	return step == Step.INCUBATOR


func is_naming() -> bool:
	return step == Step.NAME


func message_text() -> String:
	return _message.text


func title_text() -> String:
	return _title.text


func back_button() -> Button:
	return _back


func remove_button() -> Button:
	return _remove


func adornment_button() -> Button:
	return _adorn


func is_choosing_adornment() -> bool:
	return step == Step.ADORNMENT


func name_edit() -> LineEdit:
	return _name_edit


func banner_shown() -> bool:
	return _banner_shown


func banner_text() -> String:
	return _banner_label.text


func banner_visible() -> bool:
	return _banner.visible


func banner_layer() -> int:
	return _banner.layer


func is_hatching() -> bool:
	return step == Step.HATCHING


func crack_count() -> int:
	return _egg_art.cracks


func set_creature_name(value: String) -> void:
	creature_name = value
	if _name_edit.text != value:
		_name_edit.text = value


## Escolhe o ovo da lista: pronto → nascimento (com o time cheio, a criatura
## vai para o estábulo, Story 3.4); senão → escolher a incubadora.
func select_egg(egg: EggState) -> void:
	if _data == null or not _data.hatchery.eggs.has(egg):
		return
	_egg = egg
	if Hatchery.is_ready(egg):
		## Punição (Story 4.6): os ovos ficam quietos até ela acabar; o nome nem abre.
		if _is_punished():
			_message.text = tr("INCUBATOR.PUNISHED")
			_go(Step.LIST, _data.hatchery.eggs.find(egg))
			return
		if not ContentDB.has_species(egg.species_id):
			_message.text = tr(Hatchery.ERR_NO_SPECIES)
			_go(Step.LIST, _data.hatchery.eggs.find(egg))
			return
		_start_hatching()
		return
	_message.text = ""
	_go(Step.INCUBATOR, EggFactory.incubator_type_for(egg.species_id))


## Linha de incubadora: não alugada → aluga; alugada → põe o ovo.
func choose_incubator(type: int) -> void:
	if step != Step.INCUBATOR or _egg == null:
		return
	## Não aluga uma incubadora que não serve para este ovo (revisão da 3.2).
	if EggFactory.incubator_type_for(_egg.species_id) != type:
		_message.text = tr(Hatchery.ERR_WRONG_TYPE)
		_go(Step.INCUBATOR, type)
		return
	if not _data.hatchery.rented_incubators.has(type):
		var rent_error := Hatchery.rent_paid(_data, type)
		var missing := maxi(0, Hatchery.rent_cost(_data) - Economy.coins(_data))
		_message.text = tr(rent_error).format({"n": missing}) if rent_error != "" else tr("INCUBATOR.RENTED").format({"type": _type_name(type)})
		_go(Step.INCUBATOR, type)
		return
	var problem := Hatchery.place(_data.hatchery, _egg, type)
	if problem != "":
		_message.text = tr(problem)
		_go(Step.INCUBATOR, type)
		return
	var key := "INCUBATOR.PLACED_ONE" if _egg.days_left == 1 else "INCUBATOR.PLACED"
	_message.text = tr(key).format({"species": _species_name(_egg.species_id), "type": _type_name(type), "days": _egg.days_left})
	## UX: ovo → incubadora → adorno opcional → contagem (Story 3.3).
	if _can_adorn():
		_adorn_return = Step.LIST
		_go(Step.ADORNMENT)
	else:
		_go(Step.LIST, _data.hatchery.eggs.find(_egg))


## Botão "Adorno" do passo da incubadora: abre a escolha do adorno.
func open_adornments() -> void:
	if step != Step.INCUBATOR or not _can_adorn():
		return
	_message.text = ""
	_adorn_return = Step.INCUBATOR
	_go(Step.ADORNMENT)


## Aplica o adorno escolhido no ovo (recusa com o motivo e fica no passo).
func choose_adornment(adornment: AdornmentData) -> void:
	if step != Step.ADORNMENT or _egg == null:
		return
	var problem := Hatchery.apply_adornment(_data.hatchery, _egg, adornment, _data.inventory)
	if problem != "":
		_message.text = tr(problem)
		_go(Step.ADORNMENT, maxi(0, _usable().find(adornment)))
		return
	_message.text = tr("INCUBATOR.ADORN_APPLIED").format({"name": adornment.item_name, "species": _species_name(_egg.species_id)})
	_go(Step.LIST, _data.hatchery.eggs.find(_egg))


## "Sem adorno": volta à lista sem aplicar nada.
func skip_adornment() -> void:
	if step != Step.ADORNMENT:
		return
	_go(Step.LIST, _data.hatchery.eggs.find(_egg) if _egg != null else 0)


func remove_from_incubator() -> void:
	if step != Step.INCUBATOR or _egg == null:
		return
	Hatchery.remove(_data.hatchery, _egg)
	_message.text = ""
	_go(Step.LIST, _data.hatchery.eggs.find(_egg))


## Confirma o nome: a criatura nasce, entra no time e o GameEvents avisa.
func confirm_name() -> CreatureData:
	if step != Step.NAME or _egg == null:
		return null
	## Defesa (Story 4.6): a punição pode começar com o nome já aberto; nada nasce então.
	if _is_punished():
		_message.text = tr("INCUBATOR.PUNISHED")
		_go(Step.LIST, _data.hatchery.eggs.find(_egg))
		return null
	var problem := Hatchery.hatch_error(_data.hatchery, _egg, creature_name, _data.inventory)
	if problem != "":
		_message.text = tr(problem)
		_refresh_confirm()
		return null
	var egg := _egg
	var creature := Hatchery.hatch(_data.hatchery, egg, creature_name, _data.inventory)
	if creature == null:
		_message.text = tr("INCUBATOR.HATCH_FAILED")
		return null
	_egg = null
	var hatched_key := "INCUBATOR.HATCHED_TO_STABLE" if _data.inventory.stable_creatures.has(creature) else "INCUBATOR.HATCHED"
	_message.text = tr(hatched_key).format({"name": Loc.t(creature.creature_name)})
	GameEvents.egg_hatched.emit(egg, creature)
	_go(Step.LIST)
	if after_hatching.is_valid():
		after_hatching.call(egg, creature)
	return creature


## Volta um passo; na lista, fecha. Durante a rachadura, nada.
func go_back() -> void:
	match step:
		Step.HATCHING:
			return
		Step.LIST:
			close()
		Step.ADORNMENT:
			if _adorn_return == Step.INCUBATOR and _egg != null:
				_message.text = ""
				_go(Step.INCUBATOR, _egg.incubator_type)
			else:
				skip_adornment()
		_:
			var index := _data.hatchery.eggs.find(_egg) if _egg != null else 0
			_message.text = ""
			_go(Step.LIST, index)


## Punição em curso ou esperando a escolha (Story 4.6): nenhum ovo choca. Sem
## calendário (dado solto de teste), não há punição.
func _is_punished() -> bool:
	return _data != null and WarningServiceScript.is_punished(_data.calendar)


# --- Nascimento ---

func _start_hatching() -> void:
	creature_name = StarterEggs.default_name(_egg.species_id)
	_stop_hatching()
	if before_hatching.is_valid():
		## A rachadura espera: sem Voltar enquanto a cena dura.
		_go(Step.HATCHING)
		_egg_art.cracks = 0
		if before_hatching.call(_egg, _crack):
			return
	_crack()


func _crack() -> void:
	if not _open or _egg == null:
		return
	if not animate:
		_egg_art.cracks = CRACK_STEPS
		_show_banner()
		_go(Step.NAME)
		return
	_go(Step.HATCHING)
	_egg_art.cracks = 0
	_hatch_tween = create_tween()
	for i in CRACK_STEPS:
		_hatch_tween.tween_interval(crack_seconds)
		_hatch_tween.tween_callback(func() -> void: _egg_art.cracks = i + 1)
	_hatch_tween.tween_callback(_show_banner)
	_hatch_tween.tween_interval(banner_seconds)
	_hatch_tween.tween_callback(func() -> void:
		if _open and step == Step.HATCHING:
			_go(Step.NAME))


## Para a rachadura e some com o banner (fechar, reabrir, novo nascimento).
func _stop_hatching() -> void:
	for tween in [_hatch_tween, _banner_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_hatch_tween = null
	_banner_tween = null
	_banner_shown = false
	if _banner != null:
		_banner.visible = false


func _show_banner() -> void:
	if not _open:
		return
	_banner_shown = true
	Sfx.play(&"nascimento")
	_banner.visible = true
	if not is_inside_tree():
		return
	_banner_tween = create_tween()
	_banner_tween.tween_interval(banner_seconds)
	_banner_tween.tween_callback(func() -> void: _banner.visible = false)


# --- Desenho ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	go_back()


## O LineEdit em edição come o ui_cancel; aqui ele volta direto (revisão da 3.1).
func _on_name_gui_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		_name_edit.accept_event()
		go_back()


func _go(next: Step, focus_index: int = 0) -> void:
	step = next
	_clear_rows()
	_egg_art.visible = step == Step.HATCHING or step == Step.NAME
	if _egg != null:
		_egg_art.texture = ItemIcon.egg(_egg.species_id)
	_name_box.visible = step == Step.NAME
	_confirm.visible = step == Step.NAME
	_remove.visible = step == Step.INCUBATOR and _egg != null and _egg.incubator_type != EggState.NO_INCUBATOR
	_adorn.visible = step == Step.INCUBATOR and _can_adorn()
	_back.visible = step != Step.HATCHING
	_back.text = tr("INCUBATOR.CLOSE") if step == Step.LIST else tr("INCUBATOR.BACK")
	var day := _data.calendar.day if _data != null and _data.calendar != null else 1
	_title.text = tr("INCUBATOR.TITLE").format({"day": day})
	match step:
		Step.LIST:
			_build_list()
		Step.INCUBATOR:
			_build_incubators()
		Step.ADORNMENT:
			_build_adornments()
		Step.NAME:
			_name_edit.text = creature_name
			_refresh_confirm()
	_adapt_to_text_size()
	_link_focus()
	_focus_step(focus_index)


## Com o texto maior o painel usa a largura da janela e as linhas quebram.
func _adapt_to_text_size() -> void:
	var big := BigText.on()
	var width := _viewport_width() - 4.0 * BigText.MARGIN if big else _viewport_width() * WIDTH_FRACTION
	_panel.custom_minimum_size = Vector2(width, 0)
	## Sempre quebram: a frase de outro idioma é mais longa (Story 10.7).
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if big:
		BigText.wrap(_rows_box)
		_fit_later()


## Adiado para o texto que quebra já ter a altura final.
func _fit_later() -> void:
	if is_inside_tree():
		_fit_scroll.call_deferred()


func _fit_scroll() -> void:
	if not _open:
		return
	if BigText.on():
		BigText.fit(_scroll, _rows_box, _panel)
		return
	var limit := get_viewport().get_visible_rect().size.y - LIST_REST if is_inside_tree() else INF
	## Cada linha a mais do título ou da mensagem sai da lista.
	for label: Label in [_title, _message]:
		limit -= maxf(0.0, label.get_combined_minimum_size().y - label.get_line_height())
	_scroll.custom_minimum_size.y = minf(_rows_box.get_combined_minimum_size().y, limit)


func _build_list() -> void:
	var eggs: Array[EggState] = _data.hatchery.eggs if _data != null else ([] as Array[EggState])
	if eggs.is_empty() and _message.text == "":
		_message.text = tr("INCUBATOR.NO_EGGS")
	## Story 10.4: enquanto o ovo está fora, a lista diz por quê.
	var missing := EggTheft.note(_data)
	if missing != "":
		var note := _label(missing)
		note.name = "Missing"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows_box.add_child(note)
	for egg in eggs:
		var row := _button(_egg_text(egg), func() -> void: select_egg(egg))
		## A linha quebra em vez de empurrar a tela (Story 10.7: texto mais longo).
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ItemIcon.apply(row, ItemIcon.egg(egg.species_id))
		_rows_box.add_child(row)


func _build_incubators() -> void:
	## O desenho vai uma vez só, no título: nas 11 linhas a lista não caberia em 640x360.
	var header := HBoxContainer.new()
	var icon := ItemIcon.rect(ItemIcon.incubator())
	## Sem reduzir: as bordas vazias do desenho passam do espaço, e a linha não cresce.
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size.y = 16
	header.add_child(icon)
	header.add_child(_label(tr("INCUBATOR.CHOOSE").format({"species": _species_name(_egg.species_id)})))
	_rows_box.add_child(header)
	for type in CreatureType.Type.values():
		var row := _button(_incubator_text(type), func() -> void: choose_incubator(type))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows_box.add_child(row)


## Adornos que servem no ovo (nome, quantidade e efeito curto) e "Sem adorno".
func _build_adornments() -> void:
	var heading := _label(tr("INCUBATOR.ADORN_CHOOSE").format({"species": _species_name(_egg.species_id)}))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows_box.add_child(heading)
	for adornment in _usable():
		var text := tr("INCUBATOR.ADORN_ROW").format({
			"name": Loc.t(adornment.item_name),
			"count": _data.inventory.count_of(adornment),
			"effect": _adornment_effect(adornment),
		})
		var row := _button(text, func() -> void: choose_adornment(adornment))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ItemIcon.apply(row, ItemIcon.of(adornment))
		_rows_box.add_child(row)
	_rows_box.add_child(_button(tr("INCUBATOR.ADORN_NONE"), skip_adornment))


func _adornment_effect(adornment: AdornmentData) -> String:
	match adornment.kind:
		AdornmentData.Kind.ATRIBUTO:
			## Conteúdo inválido (atributo fora do enum) não quebra o passo.
			var attr_key = CombatAttributes.AttributeType.find_key(adornment.attribute)
			if attr_key == null:
				return ""
			return tr("INCUBATOR.ADORN_EFFECT_ATTR").format({"bonus": adornment.attribute_bonus, "attribute": tr("ATTR." + attr_key)})
		AdornmentData.Kind.SKILL:
			var ability_name := Loc.t(adornment.ability.ability_name) if adornment.ability != null else ""
			return tr("INCUBATOR.ADORN_EFFECT_SKILL").format({"ability": ability_name})
		AdornmentData.Kind.CHOCAR:
			var key := "INCUBATOR.ADORN_EFFECT_HATCH_ONE" if adornment.hatch_days_cut == 1 else "INCUBATOR.ADORN_EFFECT_HATCH"
			return tr(key).format({"days": adornment.hatch_days_cut})
	return ""


## O ovo escolhido (na incubadora, sem adorno, não pronto) tem um adorno da
## bolsa que dá para aplicar agora.
func _can_adorn() -> bool:
	return _data != null and _egg != null and not _usable().is_empty()


func _usable() -> Array[AdornmentData]:
	if _data == null or _egg == null:
		return []
	return Hatchery.usable_adornments(_data.hatchery, _egg, _data.inventory)


func _egg_text(egg: EggState) -> String:
	var text := _egg_base_text(egg)
	if egg.adornment_id != &"" and ContentDB.has_adornment(egg.adornment_id):
		text = tr("INCUBATOR.EGG_ADORNED").format({"text": text, "adornment": Loc.t(ContentDB.adornment(egg.adornment_id).item_name)})
	return text


func _egg_base_text(egg: EggState) -> String:
	var species := _species_name(egg.species_id)
	if Hatchery.is_ready(egg):
		return tr("INCUBATOR.EGG_READY").format({"species": species})
	var inside := egg.incubator_type != EggState.NO_INCUBATOR
	var key := "INCUBATOR.EGG_IN" if inside else "INCUBATOR.EGG_OUT"
	if egg.days_left == 1:
		key += "_ONE"
	return tr(key).format({"species": species, "days": egg.days_left, "type": _type_name(egg.incubator_type) if inside else ""})


func _incubator_text(type: int) -> String:
	var type_label := _type_name(type)
	if not _data.hatchery.rented_incubators.has(type):
		var cost := Hatchery.rent_cost(_data)
		if cost <= 0:
			return tr("INCUBATOR.INC_LOAN").format({"type": type_label})
		return tr("INCUBATOR.INC_RENT").format({"type": type_label, "price": cost})
	var occupant := Hatchery.occupant(_data.hatchery, type)
	if occupant == null:
		return tr("INCUBATOR.INC_FREE").format({"type": type_label})
	return tr("INCUBATOR.INC_BUSY").format({"type": type_label, "species": _species_name(occupant.species_id)})


func _focus_step(index: int) -> void:
	if not is_inside_tree() or step == Step.HATCHING:
		return
	if step == Step.NAME:
		_name_edit.grab_focus()
		return
	var buttons := rows()
	if buttons.is_empty():
		_back.grab_focus()
	else:
		buttons[clampi(index, 0, buttons.size() - 1)].grab_focus()


## Anel de foco só entre os controles do passo (o primeiro e o último dão a volta).
func _link_focus() -> void:
	var ring: Array[Control] = []
	if step == Step.NAME:
		ring.append(_name_edit)
		ring.append(_confirm)
	else:
		for row in rows():
			ring.append(row)
		if _remove.visible:
			ring.append(_remove)
		if _adorn.visible:
			ring.append(_adorn)
	if _back.visible:
		ring.append(_back)
	var count := ring.size()
	for i in count:
		var control := ring[i]
		var prev := control.get_path_to(ring[(i - 1 + count) % count])
		var next := control.get_path_to(ring[(i + 1) % count])
		control.focus_neighbor_top = prev
		control.focus_neighbor_bottom = next
		control.focus_neighbor_left = prev
		control.focus_neighbor_right = next
		control.focus_previous = prev
		control.focus_next = next


func _refresh_confirm() -> void:
	_confirm.disabled = StarterEggs.name_error(creature_name) != ""


func _species_name(species_id: StringName) -> String:
	var key := "EGG.SPECIES_" + String(species_id).to_upper()
	var text := tr(key)
	if text != key:
		return text
	var template: CreatureData = ContentDB.species(species_id)
	return template.species if template != null and template.species != "" else String(species_id)


func _type_name(type: int) -> String:
	return tr("INCUBATOR.TYPE_%d" % type)


func _clear_rows() -> void:
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()


func _viewport_width() -> float:
	return get_viewport().get_visible_rect().size.x if is_inside_tree() else 1280.0


func _build_ui() -> void:
	_built = true
	var shade := ColorRect.new()
	shade.color = T.scrim(0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(_panel)

	var column := VBoxContainer.new()
	_panel.add_child(column)
	_title = _label("", UiTheme.LABEL_TITLE)
	_title.theme_type_variation = UiTheme.LABEL_ACCENT
	column.add_child(_title)
	_egg_art = EggArt.new()
	_egg_art.custom_minimum_size = Vector2(72, 76)
	_egg_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_egg_art)
	## Muitos ovos, com o desenho em cada linha, passam da janela: a lista rola.
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	StickScroll.attach(_scroll)
	column.add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.minimum_size_changed.connect(func() -> void:
		_fit_scroll()
		if BigText.on():
			_fit_later())
	_scroll.add_child(_rows_box)

	_name_box = VBoxContainer.new()
	column.add_child(_name_box)
	var fixed := _label("")
	Loc.bind(fixed, "INCUBATOR.NAME_LABEL")
	_name_box.add_child(fixed)
	_name_edit = LineEdit.new()
	_name_edit.max_length = StarterEggs.MAX_NAME_LENGTH
	Loc.bind(_name_edit, "INCUBATOR.NAME_PLACEHOLDER", false, &"placeholder_text")
	_name_edit.custom_minimum_size = Vector2(240, 20)
	_name_edit.mouse_entered.connect(_name_edit.grab_focus)
	_name_edit.text_changed.connect(func(text: String) -> void:
		creature_name = text
		_refresh_confirm())
	_name_edit.text_submitted.connect(func(_t: String) -> void: confirm_name())
	_name_edit.gui_input.connect(_on_name_gui_input)
	ScreenKeyboard.attach(_name_edit)
	_name_box.add_child(_name_edit)

	_message = _label("")
	_message.theme_type_variation = UiTheme.LABEL_MUTED
	_message.minimum_size_changed.connect(_fit_later)
	column.add_child(_message)

	var nav := HBoxContainer.new()
	column.add_child(nav)
	_remove = _button("", remove_from_incubator)
	Loc.bind(_remove, "INCUBATOR.REMOVE")
	nav.add_child(_remove)
	_adorn = _button("", open_adornments)
	Loc.bind(_adorn, "INCUBATOR.ADORN_BUTTON")
	nav.add_child(_adorn)
	_back = _button("", go_back)
	Loc.bind(_back, "INCUBATOR.BACK")
	nav.add_child(_back)
	_confirm = _button("", func() -> void: confirm_name())
	Loc.bind(_confirm, "INCUBATOR.CONFIRM")
	nav.add_child(_confirm)

	_banner = CanvasLayer.new()
	_banner.layer = BANNER_LAYER
	_banner.visible = false
	add_child(_banner)
	var banner_center := CenterContainer.new()
	banner_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(banner_center)
	_banner_label = _label("", UiTheme.LABEL_TITLE)
	Loc.bind(_banner_label, "INCUBATOR.BANNER")
	_banner_label.theme_type_variation = UiTheme.LABEL_ACCENT
	banner_center.add_child(_banner_label)


func _label(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


func _button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(120, 20)
	btn.focus_mode = Control.FOCUS_ALL
	## Mouse = foco, mas sem tirar o foco do campo do nome (revisão da 3.1).
	btn.mouse_entered.connect(func() -> void:
		if not btn.is_visible_in_tree() or btn.focus_mode == Control.FOCUS_NONE:
			return
		if _name_edit != null and _name_edit.has_focus():
			return
		btn.grab_focus())
	btn.pressed.connect(callback)
	return btn
