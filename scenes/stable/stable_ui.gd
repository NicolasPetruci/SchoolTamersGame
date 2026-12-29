extends CanvasLayer
## Tela do estábulo (Story 3.4, FR30): o time de 3 e as criaturas guardadas.
## Passos: LIST (o time em ordem e as guardadas) → CREATURE (o que fazer com a
## escolhida: pôr na frente, guardar, levar para o time ou trocar por uma do
## time). A regra fica no Stable; esta tela só mostra e encaminha. Até o hub
## da escola (4.3) abre pela estação do estábulo no mapa.
##
## Foco e entrada seguem o guia do project-context: foco guardado e devolvido,
## anel só entre os controles do passo, mouse = foco, ui_cancel volta um passo
## e fecha na lista, grupo blocks_player_movement enquanto aberta, largura
## relida a cada abertura.

enum Step { LIST, CREATURE }

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const BigText := preload("res://scenes/common/big_text.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
## Resgate das confiscadas com pontos de Provação (Story 7.2), por cima desta tela.
const TrialShopScript := preload("res://scenes/trials/trial_shop_ui.gd")

## Camada das telas do mapa (tabela do project-context: Caderno 12).
const LAYER := 12
const COLOR_BACKGROUND := T.NIGHT_900
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_MUTED := T.MUTED
const COLOR_FOCUS := T.STAR_GOLD
const WIDTH_FRACTION := 0.75
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"

var step: Step = Step.LIST

var _data: PlayerData
var _chosen: CreatureData
var _open := false
var _built := false
var _previous_focus: Control
var _panel: PanelContainer
var _title: Label
var _message: Label
var _rows_box: VBoxContainer
var _scroll: ScrollContainer
var _back: Button
var _shop: TrialShopScript
var _ransom: Button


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
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not _panel.is_ancestor_of(owner_focus) and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	_chosen = null
	_message.text = ""
	_go(Step.LIST)


func close() -> void:
	if not _open:
		return
	_open = false
	if _shop != null:
		_shop.close()
	visible = false
	step = Step.LIST
	_chosen = null
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null


func is_open() -> bool:
	return _open


# --- API (UI e teste) ---

## Os botões do passo (criaturas na lista; ações no passo da criatura).
func rows() -> Array[Button]:
	var buttons: Array[Button] = []
	if _rows_box != null:
		for child in _rows_box.get_children():
			if child is Button and not child.is_queued_for_deletion():
				buttons.append(child)
	return buttons


## Os textos que não são botão (cabeçalhos das seções e a linha do estábulo vazio).
func section_texts() -> Array[String]:
	var texts: Array[String] = []
	if _rows_box != null:
		for child in _rows_box.get_children():
			if child is Label and not child.is_queued_for_deletion():
				texts.append(child.text)
	return texts


func is_choosing() -> bool:
	return step == Step.CREATURE


func chosen() -> CreatureData:
	return _chosen


func message_text() -> String:
	return _message.text


func title_text() -> String:
	return _title.text


func back_button() -> Button:
	return _back


## Escolhe uma criatura (do time ou do estábulo) e abre as ações dela.
func select_creature(creature: CreatureData) -> void:
	if _data == null or not (_team().has(creature) or _stored().has(creature)):
		return
	_chosen = creature
	_message.text = ""
	if _team().has(creature) and Stable.store_error(_data.inventory, creature) != "":
		_message.text = tr(Stable.store_error(_data.inventory, creature))
	elif _stored().has(creature) and _team_full():
		_message.text = tr("STABLE.TEAM_FULL_HINT")
	_go(Step.CREATURE)


func move_chosen_to_front() -> void:
	if _data == null or _chosen == null:
		return
	var creature := _chosen
	_finish(creature, Stable.move_to_front(_data.inventory, creature), "STABLE.DONE_FRONT", {})


func store_chosen() -> void:
	if _data == null or _chosen == null:
		return
	var creature := _chosen
	_finish(creature, Stable.store(_data.inventory, creature), "STABLE.DONE_STORE", {})


func take_chosen() -> void:
	if _data == null or _chosen == null:
		return
	var creature := _chosen
	_finish(creature, Stable.take(_data.inventory, creature), "STABLE.DONE_TAKE", {})


## Troca a escolhida (do estábulo) por `team_creature`, que vai para o lugar dela.
func swap_chosen_with(team_creature: CreatureData) -> void:
	if _data == null or _chosen == null:
		return
	var creature := _chosen
	var problem := Stable.swap(_data.inventory, team_creature, creature)
	_finish(creature, problem, "STABLE.DONE_SWAP", {"other": Loc.t(team_creature.creature_name) if team_creature != null else ""})


## A tela de resgate, por cima desta. Nula antes do primeiro uso.
func shop() -> TrialShopScript:
	return _shop


## O botão das confiscadas; nulo sem confiscadas ou durante a punição.
func ransom_button() -> Button:
	return _ransom if is_instance_valid(_ransom) and not _ransom.is_queued_for_deletion() else null


func open_ransom() -> void:
	if not _open or ransom_button() == null:
		return
	if _shop == null:
		_shop = TrialShopScript.new()
		add_child(_shop)
		_shop.closed.connect(_on_shop_closed)
	_message.text = ""
	_shop.open_for(_data, TrialShopScript.Mode.CREATURES)


## A lista mudou com o resgate: redesenha, com o foco de volta nas confiscadas.
func _on_shop_closed() -> void:
	if _open:
		_go(Step.LIST, _team().size() + _stored().size())


## Volta um passo; na lista, fecha.
func go_back() -> void:
	match step:
		Step.LIST:
			close()
		_:
			var creature := _chosen
			_chosen = null
			_message.text = ""
			_go(Step.LIST, _row_index(creature))


# --- Desenho ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	go_back()


## Resultado de uma ação: a mensagem (sucesso ou motivo) e a volta à lista,
## com o foco na criatura. A recusa também volta (revisão da 3.4: senão os
## botões do passo podiam ficar mortos, com a lista mudada por fora).
func _finish(creature: CreatureData, problem: String, done_key: String, extra: Dictionary) -> void:
	if creature == null:
		return
	if problem != "":
		_message.text = tr(problem)
	else:
		var values := {"name": Loc.t(creature.creature_name)}
		values.merge(extra)
		_message.text = tr(done_key).format(values)
	_chosen = null
	_go(Step.LIST, _row_index(creature))


func _go(next: Step, focus_index: int = 0) -> void:
	step = next
	_clear_rows()
	_title.text = tr("STABLE.TITLE")
	_back.text = tr("STABLE.CLOSE") if step == Step.LIST else tr("STABLE.BACK")
	match step:
		Step.LIST:
			_build_list()
		Step.CREATURE:
			_build_actions()
	_adapt_to_text_size()
	_scroll.scroll_vertical = 0
	_link_focus()
	_focus_step(focus_index)
	_fit_later()


## Com o texto maior o painel usa a largura da janela e as linhas quebram.
func _adapt_to_text_size() -> void:
	var big := BigText.on()
	var width := _viewport_width() - 4.0 * BigText.MARGIN if big else _viewport_width() * WIDTH_FRACTION
	_panel.custom_minimum_size = Vector2(width, 0)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if big else TextServer.AUTOWRAP_OFF
	if big:
		BigText.wrap(_rows_box)


## Muitas criaturas guardadas não cabem na janela: a lista rola.
func _fit_later() -> void:
	if is_inside_tree():
		BigText.fit.bind(_scroll, _rows_box, _panel).call_deferred()


func _build_list() -> void:
	var team := _team()
	_rows_box.add_child(_label(tr("STABLE.TEAM_HEADER").format({"count": team.size(), "max": InventoryData.MAX_TAMED_CREATURES})))
	for i in team.size():
		var creature := team[i]
		var text := tr("STABLE.TEAM_ROW").format({"pos": i + 1, "text": _creature_text(creature)})
		var row := _button(text, func() -> void: select_creature(creature))
		row.icon = ArtLibrary.creature_icon(creature)
		## A linha quebra em vez de empurrar a tela (Story 10.7: texto mais longo).
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows_box.add_child(row)
	## Time vazio com criaturas confiscadas (Story 4.6): diz onde elas estão, em vez de
	## deixar a seção vazia sem explicação.
	var seized := _seized()
	if team.is_empty() and not seized.is_empty():
		_rows_box.add_child(_muted_label(tr("STABLE.SEIZED_TEAM")))
	var stored := _stored()
	_rows_box.add_child(_label(tr("STABLE.STORED_HEADER").format({"count": stored.size()})))
	if stored.is_empty():
		var empty := _label(tr("STABLE.EMPTY"))
		empty.theme_type_variation = UiTheme.LABEL_MUTED
		_rows_box.add_child(empty)
	for creature in stored:
		var row := _button(_creature_text(creature), func() -> void: select_creature(creature))
		row.icon = ArtLibrary.creature_icon(creature)
		## A linha quebra em vez de empurrar a tela (Story 10.7: texto mais longo).
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows_box.add_child(row)
	## Confiscadas (Story 4.6): resgate por pontos de Provação (7.2). Durante a
	## punição das advertências fica só o rótulo.
	if not seized.is_empty():
		var values := {"count": seized.size(), "points": TrialPoints.creature_price(), "have": TrialPoints.balance(_data)}
		if WarningService.is_punished(_data.calendar):
			_rows_box.add_child(_muted_label(tr("STABLE.SEIZED").format(values)))
		else:
			_ransom = _button(tr("STABLE.SEIZED_RANSOM").format(values), open_ransom)
			_ransom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_rows_box.add_child(_ransom)


func _build_actions() -> void:
	var team := _team()
	if team.has(_chosen):
		if team.find(_chosen) > 0:
			_rows_box.add_child(_button(tr("STABLE.FRONT"), move_chosen_to_front))
		var store := _button(tr("STABLE.STORE"), store_chosen)
		## A última do time (ou a última de pé) não sai; o motivo já está na mensagem.
		store.disabled = Stable.store_error(_data.inventory, _chosen) != ""
		_rows_box.add_child(store)
	elif not _team_full():
		_rows_box.add_child(_button(tr("STABLE.TAKE"), take_chosen))
	else:
		for member in team:
			var swap := _button(tr("STABLE.SWAP").format({"name": Loc.t(member.creature_name)}), func() -> void: swap_chosen_with(member))
			## Trocar a última de pé por uma caída é recusado (revisão da 3.4).
			swap.disabled = Stable.swap_error(_data.inventory, member, _chosen) != ""
			swap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_rows_box.add_child(swap)


## "Nome — Espécie · Nv N · Vida a/b" (+ "· caída" sem vida).
func _creature_text(creature: CreatureData) -> String:
	var text := tr("STABLE.ROW").format({
		"name": Loc.t(creature.creature_name),
		"species": _species_name(creature),
		"level": creature.level,
		"vida": creature.vida.current_value,
		"max": creature.vida.max_value,
	})
	if not creature.is_alive():
		text = tr("STABLE.ROW_FALLEN").format({"text": text})
	return text


func _species_name(creature: CreatureData) -> String:
	if creature.species_id != &"":
		var key := "EGG.SPECIES_" + String(creature.species_id).to_upper()
		var text := tr(key)
		if text != key:
			return text
	return Loc.t(creature.species)


## Índice da criatura na lista (time, depois as guardadas), para o foco.
func _row_index(creature: CreatureData) -> int:
	var team := _team()
	if team.has(creature):
		return team.find(creature)
	var stored_index := _stored().find(creature)
	return team.size() + stored_index if stored_index >= 0 else 0


func _team() -> Array[CreatureData]:
	return _data.inventory.tamed_creatures if _data != null else ([] as Array[CreatureData])


func _stored() -> Array[CreatureData]:
	return _data.inventory.stable_creatures if _data != null else ([] as Array[CreatureData])


## Confiscadas pela escola (Story 4.6): fora do time e do estábulo, só aparecem como rótulo.
func _seized() -> Array[CreatureData]:
	return _data.inventory.seized_creatures if _data != null else ([] as Array[CreatureData])


func _team_full() -> bool:
	return _team().size() >= InventoryData.MAX_TAMED_CREATURES


## Foco no item do índice pedido; se ele estiver desabilitado, no primeiro
## habilitado; sem nenhum, no Voltar/Fechar.
func _focus_step(index: int) -> void:
	var enabled: Array[Button] = []
	for row in rows():
		if not row.disabled:
			enabled.append(row)
	var buttons := rows()
	if not buttons.is_empty():
		var wanted := buttons[clampi(index, 0, buttons.size() - 1)]
		if not wanted.disabled:
			wanted.grab_focus()
			return
	if enabled.is_empty():
		_back.grab_focus()
	else:
		enabled[0].grab_focus()


## Anel de foco só entre os controles do passo (o primeiro e o último dão a
## volta). Botão desabilitado fica fora (revisão da 3.4: as setas não param nele).
func _link_focus() -> void:
	var ring: Array[Control] = []
	for row in rows():
		if not row.disabled:
			ring.append(row)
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
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	StickScroll.attach(_scroll)
	column.add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_rows_box)

	_message = _label("")
	_message.theme_type_variation = UiTheme.LABEL_MUTED
	_message.minimum_size_changed.connect(_fit_later)
	column.add_child(_message)

	var nav := HBoxContainer.new()
	column.add_child(nav)
	_back = _button("", go_back)
	Loc.bind(_back, "STABLE.BACK")
	nav.add_child(_back)


## Rótulo de texto apagado (linhas de aviso, sem botão).
func _muted_label(text: String) -> Label:
	var label := _label(text)
	label.theme_type_variation = UiTheme.LABEL_MUTED
	return label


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
	btn.mouse_entered.connect(func() -> void:
		if btn.is_visible_in_tree() and not btn.disabled:
			btn.grab_focus())
	btn.pressed.connect(callback)
	return btn
