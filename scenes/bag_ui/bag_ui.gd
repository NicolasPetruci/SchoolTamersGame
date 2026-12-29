extends CanvasLayer

## A mochila fora do Caderno, hoje a do combate (Story 9.6): um corpo de couro com
## os 4 bolsos como abas (Criaturas / Cura / Gerais / Chave), a lista do bolso à
## esquerda (grade de objetos ou as criaturas) e, à direita, o papel com os detalhes
## do item em foco ou a ficha. A luta continua visível atrás. O Caderno tem a mesma
## mochila em scenes/notebook/bag_page.gd; o desenho dos itens vem do item_icon.
enum Tab { CREATURES, HEALING, GENERAL, KEY }

## Emitido so' quando combat_mode esta ligado e o jogador clica numa linha de
## item de CURA (ver _on_item_row_pressed) — quem abriu a bolsa (combat.gd:
## _open_combat_bag) decide o que fazer com isso.
signal item_use_requested(stack: ItemStackData)
## Emitido so' quando combat_mode esta ligado e o jogador clica em "Trocar"
## numa criatura do banco (ver _on_creature_swap_pressed) — combat.gd:
## _on_combat_swap_requested decide o que fazer com isso.
signal creature_swap_requested(creature: CreatureData)

## Ligado pelo dialog de combate (ver combat.gd:_open_combat_bag) — muda
## a interatividade das abas "Cura" (ver _build_item_tab) e "Criaturas" (ver
## _build_creatures_tab). No overworld (uso normal) fica sempre false.
var combat_mode: bool = false
## Bolsa e time desta luta em vez dos do save (Story 8.4, PvP): cópias, então a
## ficha também não deixa distribuir pontos.
var combat_inventory: InventoryData = null
## Falso numa luta sem itens (Story 7.1): as abas de item aparecem riscadas e
## desabilitadas, com uma linha explicando.
var items_allowed: bool = true
var _panel: PanelContainer
## A rolagem da lista do bolso e a do papel (detalhes ou ficha).
var _list_scroll: ScrollContainer
var _scroll: ScrollContainer
var _detail_panel: PanelContainer
var _detail_box: VBoxContainer
var _action_button: Button
var _detail_stack: ItemStackData
## Botões da lista do bolso, na ordem do foco, e quantas colunas eles formam.
var _list_buttons: Array[Button] = []
var _columns := 1
var _previous_focus: Control
const Loc := preload("res://common/loc.gd")
## Quanto cima/baixo rolam a ficha com a rolagem focada.
const SCROLL_STEP := 32
const ArtLibrary := preload("res://common/art_library.gd")
const ItemViews := preload("res://scenes/common/item_views.gd")
const LeatherPanel := preload("res://scenes/common/leather_panel.gd")
const CREATURE_ICON_SCALE := 2
## Tamanho máximo do couro e a folga mínima em volta, por onde se vê a luta.
const MAX_SIZE := Vector2(448, 248)
const MARGIN := Vector2(48, 24)
const DETAIL_FRACTION := 0.44
## Quanto escurece o que está atrás: pouco, a luta continua à vista.
const DIM := 0.3
## So' preenchido em combat_mode — quem esta lutando agora (nao mostra botao
## de troca pra ela mesma) e quem esta no banco (ganha botao de troca).
var active_combat_creature: CreatureData = null
var bench_creatures: Array[CreatureData] = []
## So' em combat_mode — quem saiu pelo Portal do Fim (CombatState.creatures_out):
## fica fora ate o fim da luta, sem botao de troca.
var creatures_out: Dictionary = {}
## So' preenchido em combat_mode — a unidade de combate da criatura ativa,
## de onde saem os valores EFETIVOS (movimento/esquivas com bonus de guardas
## e Lentidao, reserva de Sobremana/Sobrevigor). Fora do combate a bolsa
## mostra so' o valor base salvo no CreatureData.
var active_combat_unit: CombatUnit = null
## Ligado por combat.gd:_open_forced_swap_bag quando a criatura ativa caiu e
## ainda ha' banco vivo — a escolha e' OBRIGATORIA: sem Fechar/Salvar e sem
## abas de item (so' a de Criaturas), pra' nao dar pra' sair sem escolher.
var forced_swap: bool = false

const TAB_LABEL_KEYS := {
	Tab.CREATURES: "BAG_PAGE.POCKET_0",
	Tab.HEALING: "BAG_PAGE.POCKET_1",
	Tab.GENERAL: "BAG_PAGE.POCKET_2",
	Tab.KEY: "BAG_PAGE.POCKET_3",
}

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const PAPER_THEME := preload(UiTheme.PAPER_PATH)
## Reserva da criatura sem arte nem retrato.
const FALLBACK_CREATURE_ICON_PATH := "res://tiles/eyeball_01.png"
const EMPTY_KEYS := {
	Tab.HEALING: "BACKPACK.EMPTY_HEALING",
	Tab.GENERAL: "BACKPACK.EMPTY_GENERAL",
	Tab.KEY: "BACKPACK.EMPTY_KEY",
}

## Tela do repertório do aluno (Story 2.6): aberta pelo botão "Repertório",
## só fora de combate e com aluno.
const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
## Marca do bolso aberto: o texto também diz qual é, não só a cor.
const ACTIVE_MARK := "▸ "
## A ficha da criatura e os pontos de atributo, comuns a esta bolsa e ao Caderno.
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")

var _active_tab: Tab = Tab.CREATURES
var _title_label: Label
var _tab_bar: HBoxContainer
var _bottom_row: HBoxContainer
var _repertoire_button: Button
var _repertoire_ui: CanvasLayer
var _tab_buttons: Dictionary = {}
var _content_container: VBoxContainer
var _creature_detail_container: VBoxContainer
var _attribute_points_container: VBoxContainer
## Persiste entre refreshes (ex: depois de gastar um ponto de atributo) pra
## nao perder o "quem esta selecionado" ao reconstruir a aba.
var _selected_creature: CreatureData = null

var _fallback_creature_icon: Texture2D

func _ready() -> void:
	visible = false
	_fallback_creature_icon = load(FALLBACK_CREATURE_ICON_PATH) as Texture2D
	_build_ui()

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func open() -> void:
	## Aplicado aqui (e nao em _build_ui) porque quem abre pode setar
	## forced_swap depois do add_child — open() sempre vem por ultimo.
	_title_label.text = tr("BAG.CHOOSE_NEXT") if forced_swap else tr("BAG.TITLE")
	_tab_bar.visible = not forced_swap
	_bottom_row.visible = not forced_swap
	_repertoire_button.visible = _can_open_repertoire()
	if forced_swap:
		_active_tab = Tab.CREATURES
	if not visible:
		var focused := get_viewport().gui_get_focus_owner()
		_previous_focus = focused if focused != null and not is_ancestor_of(focused) else null
		get_viewport().gui_release_focus()
	_fit_to_screen()
	_refresh()
	visible = true
	_focus_list(0)

## Em combat_mode isso e' sempre uma instancia descartavel criada so' pra
## esse dialog (ver combat.gd:_open_combat_bag) — se liberta sozinha ao
## fechar. A bolsa persistente do overworld (combat_mode=false) so' esconde.
func close() -> void:
	visible = false
	## A tela do repertório é uma CanvasLayer própria: fecha junto, sem aplicar.
	if _repertoire_ui != null and _repertoire_ui.is_open():
		_repertoire_ui.cancel()
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() \
			and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	if combat_mode:
		queue_free()

## Lido no _input, antes da GUI e do combate: o B/Esc fecha (a troca obrigatória
## só o engole) e Q/E ou LB/RB trocam de bolso.
func _input(event: InputEvent) -> void:
	if not visible or (_repertoire_ui != null and _repertoire_ui.is_open()):
		return
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if not forced_swap:
			close()
		return
	var step := 0
	if event.is_action_pressed(&"notebook_tab_next") and not event.is_echo():
		step = 1
	elif event.is_action_pressed(&"notebook_tab_prev") and not event.is_echo():
		step = -1
	if step != 0 and not forced_swap:
		get_viewport().set_input_as_handled()
		_active_tab = posmod(_active_tab + step, Tab.size()) as Tab
		_refresh()
		_focus_list(0)

## Mede o couro pela janela de agora: sobra uma moldura por onde se vê a luta.
func _fit_to_screen() -> void:
	var view := get_viewport().get_visible_rect().size
	var size := Vector2(minf(MAX_SIZE.x, view.x - MARGIN.x), minf(MAX_SIZE.y, view.y - MARGIN.y))
	_panel.offset_left = -floorf(size.x / 2.0)
	_panel.offset_top = -floorf(size.y / 2.0)
	_panel.offset_right = _panel.offset_left + size.x
	_panel.offset_bottom = _panel.offset_top + size.y
	_detail_panel.custom_minimum_size.x = floorf(size.x * DETAIL_FRACTION)

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.scrim(DIM)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	_panel = LeatherPanel.new(true)
	_panel.name = "Leather"
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	add_child(_panel)

	var content := VBoxContainer.new()
	_panel.add_child(content)

	_title_label = Label.new()
	Loc.bind(_title_label, "BAG.TITLE")
	_title_label.theme_type_variation = UiTheme.LABEL_ACCENT
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	## A fivela fica no alto: o título desce um pouco.
	_title_label.custom_minimum_size.y = LeatherPanel.ROOM + 16
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	content.add_child(_title_label)

	_tab_bar = HBoxContainer.new()
	content.add_child(_tab_bar)
	for tab in [Tab.CREATURES, Tab.HEALING, Tab.GENERAL, Tab.KEY]:
		_add_tab_button(_tab_bar, tab)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)

	_list_scroll = ScrollContainer.new()
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.follow_focus = true
	_list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_list_scroll)
	_content_container = VBoxContainer.new()
	_content_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_content_container)

	_detail_panel = PanelContainer.new()
	_detail_panel.name = "Detail"
	_detail_panel.theme = PAPER_THEME
	_detail_panel.theme_type_variation = UiTheme.PANEL_PAPER
	body.add_child(_detail_panel)
	var paper := VBoxContainer.new()
	_detail_panel.add_child(paper)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.draw_focus_border = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.gui_input.connect(_on_scroll_gui_input)
	paper.add_child(_scroll)
	StickScroll.attach(_scroll)
	var sheet := VBoxContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(sheet)
	_detail_box = VBoxContainer.new()
	sheet.add_child(_detail_box)
	_creature_detail_container = VBoxContainer.new()
	sheet.add_child(_creature_detail_container)
	_attribute_points_container = VBoxContainer.new()
	sheet.add_child(_attribute_points_container)
	_action_button = Button.new()
	_action_button.name = "Action"
	Loc.bind(_action_button, "BACKPACK.USE")
	_action_button.visible = false
	_action_button.mouse_entered.connect(_action_button.grab_focus)
	_action_button.pressed.connect(_on_action_pressed)
	paper.add_child(_action_button)

	_bottom_row = HBoxContainer.new()
	content.add_child(_bottom_row)

	## Story 2.6: o repertório só se escolhe fora de combate (a regra "só na
	## escola" é do Epic 4). Visibilidade atualizada em open().
	_repertoire_button = Button.new()
	_repertoire_button.name = "RepertoireButton"
	Loc.bind(_repertoire_button, "REPERTOIRE.OPEN")
	_repertoire_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_repertoire_button.visible = false
	_repertoire_button.pressed.connect(open_repertoire)
	_bottom_row.add_child(_repertoire_button)

	var close_btn := Button.new()
	close_btn.name = "Close"
	Loc.bind(close_btn, "COMMON.CLOSE")
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(close)
	_bottom_row.add_child(close_btn)

func _add_tab_button(parent: HBoxContainer, tab: Tab) -> void:
	var btn := Button.new()
	btn.text = tr(TAB_LABEL_KEYS[tab])
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.mouse_entered.connect(btn.grab_focus)
	btn.pressed.connect(_on_tab_pressed.bind(tab))
	parent.add_child(btn)
	_tab_buttons[tab] = btn

func _on_tab_pressed(tab: Tab) -> void:
	_active_tab = tab
	_refresh()

## Botão "Repertório": só na bolsa do overworld (não na do combate), com aluno
## na escola e fora de luta (repertório travado).
func _can_open_repertoire() -> bool:
	if combat_mode or forced_swap or GameState.player == null or GameState.player.student == null or not GameState.at_school():
		return false
	return not GameState.player.student.active_skills_locked


func repertoire_button() -> Button:
	return _repertoire_button


## Abre a tela do repertório (Story 2.6) por cima da bolsa.
func open_repertoire() -> void:
	if not _can_open_repertoire():
		return
	if _repertoire_ui == null:
		_repertoire_ui = RepertoireUI.new()
		add_child(_repertoire_ui)
	_repertoire_ui.open(GameState.player.student)


func repertoire_ui() -> CanvasLayer:
	return _repertoire_ui

func _refresh() -> void:
	var inventory := combat_inventory
	if inventory == null:
		if GameState.player == null:
			return
		inventory = GameState.player.inventory

	for tab in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tab]
		btn.theme_type_variation = UiTheme.BUTTON_POCKET_ACTIVE if tab == _active_tab else UiTheme.BUTTON_POCKET
		btn.text = (ACTIVE_MARK if tab == _active_tab else "") + tr(TAB_LABEL_KEYS[tab])

	for box: VBoxContainer in [_content_container, _detail_box, _creature_detail_container, _attribute_points_container]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_list_buttons.clear()
	_columns = 1
	_detail_stack = null
	_action_button.visible = false
	## Listas têm botões próprios: só a ficha pede foco na rolagem.
	_scroll.focus_mode = Control.FOCUS_NONE
	_detail_panel.visible = false

	match _active_tab:
		Tab.CREATURES:
			_build_creatures_tab(inventory)
		Tab.HEALING:
			_build_item_tab(inventory.healing_items)
		Tab.GENERAL:
			_build_item_tab(inventory.general_items)
		Tab.KEY:
			_build_item_tab(inventory.key_items)
	_link_focus()

func _make_row_button(icon: Texture2D, label: String) -> Button:
	var btn := Button.new()
	btn.icon = icon
	btn.text = label
	btn.theme_type_variation = UiTheme.BUTTON_ROW
	btn.add_theme_constant_override("icon_max_width", ArtLibrary.FRAME * CREATURE_ICON_SCALE)
	## Nome longo quebra a linha em vez de alargar a lista.
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_entered.connect(btn.grab_focus)
	return btn

func _creature_icon(creature: CreatureData) -> Texture2D:
	var art := ArtLibrary.creature_icon(creature, CREATURE_ICON_SCALE)
	if art != null:
		return art
	if creature.portrait != null:
		return creature.portrait
	return _fallback_creature_icon

## O forro de couro onde o conteúdo do bolso aberto fica.
func _pouch() -> VBoxContainer:
	var panel := LeatherPanel.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_container.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box

func _build_creatures_tab(inventory: InventoryData) -> void:
	var box := _pouch()
	var header := Label.new()
	header.text = tr("BAG_PAGE.TEAM").format({"n": inventory.tamed_creatures.size(), "max": InventoryData.MAX_TAMED_CREATURES})
	box.add_child(header)

	for creature in inventory.tamed_creatures:
		var points := ""
		if creature.pending_attribute_points > 0 and combat_inventory == null:
			points = tr("BAG_PAGE.POINTS").format({"n": creature.pending_attribute_points})
		var label := tr("BAG_PAGE.CREATURE_ROW").format({"name": Loc.t(creature.creature_name),
			"level": creature.level, "max": CreatureData.MAX_LEVEL, "points": points})
		if combat_mode and not creature.is_alive():
			label += tr("BAG.TAG_FAINTED")
		elif combat_mode and creatures_out.has(creature):
			label += tr("BAG.TAG_OUT")
		elif combat_mode and creature == active_combat_creature:
			label += tr("BAG.TAG_ACTIVE")
		label += "\n" + tr("BACKPACK.LIFE").format({"cur": creature.vida.current_value, "max": creature.vida.max_value})
		var btn := _make_row_button(_creature_icon(creature), label)
		btn.pressed.connect(_show_creature_detail.bind(creature))
		box.add_child(btn)
		_list_buttons.append(btn)

		## So' quem esta no banco (nao a que esta lutando agora) E viva ganha
		## o botao de troca — criatura caida nao pode entrar em campo (o
		## combate tambem rejeita, ver CombatController.replace_player_creature).
		if combat_mode and bench_creatures.has(creature) and creature.is_alive() and not creatures_out.has(creature):
			var swap_btn := Button.new()
			swap_btn.text = tr("STABLE.SWAP").format({"name": Loc.t(creature.creature_name)})
			swap_btn.mouse_entered.connect(swap_btn.grab_focus)
			swap_btn.pressed.connect(_on_creature_swap_pressed.bind(creature))
			box.add_child(swap_btn)
			_list_buttons.append(swap_btn)

	if _selected_creature != null and inventory.tamed_creatures.has(_selected_creature):
		_show_creature_detail(_selected_creature)

func _build_item_tab(stacks: Array[ItemStackData]) -> void:
	if not items_allowed:
		var rule := Label.new()
		rule.name = "NoItemsLabel"
		rule.text = tr("BAG.NO_ITEMS")
		rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.theme_type_variation = UiTheme.LABEL_ACCENT
		_content_container.add_child(rule)
	var box := _pouch()
	if stacks.is_empty():
		var empty_label := Label.new()
		empty_label.name = "Empty"
		empty_label.text = tr(EMPTY_KEYS[_active_tab])
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(empty_label)
		return

	_detail_panel.visible = true
	## O que sobra para a grade: o couro menos o papel, as margens e a barra.
	var width := _panel.offset_right - _panel.offset_left - _detail_panel.custom_minimum_size.x - 5.0 * T.SPACE_3 - 12.0
	_columns = ItemViews.columns_for(width)
	var cells := ItemViews.grid(_columns)
	box.add_child(cells)
	for stack in stacks:
		var btn := Button.new()
		ItemViews.make_cell(btn, stack.item, stack.quantity)
		btn.mouse_entered.connect(btn.grab_focus)
		btn.focus_entered.connect(_show_item_detail.bind(stack))
		## So' itens de CURA sao clicaveis em combat_mode (ver item_use_requested)
		## — gerais/chave continuam so' informativos, mesmo durante um combate.
		if not items_allowed:
			btn.disabled = true
			btn.draw.connect(_strike_through.bind(btn))
		elif combat_mode and stack.item is HealingItemData:
			btn.pressed.connect(_on_item_row_pressed.bind(stack))
		else:
			btn.pressed.connect(_show_item_detail.bind(stack))
		cells.add_child(btn)
		_list_buttons.append(btn)
	_show_item_detail(stacks[0])

## O papel com o item em foco; "Usar" só onde o item pode ser usado hoje.
func _show_item_detail(stack: ItemStackData) -> void:
	_detail_stack = stack
	for child in _detail_box.get_children():
		_detail_box.remove_child(child)
		child.queue_free()
	ItemViews.build_detail(_detail_box, stack.item, stack.quantity)
	_action_button.visible = combat_mode and items_allowed and stack.item is HealingItemData
	_link_focus()

func _on_action_pressed() -> void:
	if _detail_stack != null:
		_on_item_row_pressed(_detail_stack)

## O Button não tem texto riscado: o risco cruza a casa do item.
func _strike_through(btn: Button) -> void:
	btn.draw_line(Vector2(4, btn.size.y - 4), Vector2(btn.size.x - 4, 4), T.MUTED, 2.0)

func _on_item_row_pressed(stack: ItemStackData) -> void:
	item_use_requested.emit(stack)

func _on_creature_swap_pressed(creature: CreatureData) -> void:
	creature_swap_requested.emit(creature)

func _show_creature_detail(creature: CreatureData) -> void:
	_selected_creature = creature
	for child in _creature_detail_container.get_children():
		_creature_detail_container.remove_child(child)
		child.queue_free()

	## Unidade de combate SO' quando a criatura detalhada e' a que esta lutando
	## agora — banco e overworld mostram o valor base.
	var unit: CombatUnit = null
	if combat_mode and active_combat_unit != null and active_combat_unit.creature == creature:
		unit = active_combat_unit
	## A ficha e os botoes de pontos moram em creature_sheet.gd (a pagina Bolsa do
	## Caderno usa os mesmos).
	CreatureSheet.build_detail(_creature_detail_container, creature, unit, true)
	_detail_panel.visible = true
	_scroll.focus_mode = Control.FOCUS_ALL

	for child in _attribute_points_container.get_children():
		_attribute_points_container.remove_child(child)
		child.queue_free()
	if combat_inventory == null:
		CreatureSheet.build_points(_attribute_points_container, creature, _on_attribute_point_chosen, true)
	_link_focus()

## Primeiro item da lista do bolso (o de índice `index`); vazio, a própria aba.
func _focus_list(index: int) -> void:
	if not is_inside_tree() or not visible:
		return
	var target: Button = null
	if not _list_buttons.is_empty():
		target = _list_buttons[clampi(index, 0, _list_buttons.size() - 1)]
	elif not forced_swap:
		target = _tab_buttons[_active_tab]
	if target != null and target.is_visible_in_tree():
		target.grab_focus()

## Liga todos os vizinhos, para o foco nunca escapar para a luta atrás: abas em
## cima, a lista (grade ou linhas), o papel (botão ou ficha) e a linha de baixo.
func _link_focus() -> void:
	if not is_inside_tree():
		return
	var tabs: Array[Control] = []
	if not forced_swap:
		tabs.assign(_tab_buttons.values())
	var bottom: Array[Control] = []
	if not forced_swap:
		for child in _bottom_row.get_children():
			if child is Button and (child != _repertoire_button or _repertoire_button.visible):
				bottom.append(child)
	var paper: Array[Control] = []
	if _scroll.focus_mode == Control.FOCUS_ALL:
		paper.append(_scroll)
		for child in _attribute_points_container.get_children():
			if child is Button and not child.is_queued_for_deletion() and not child.disabled:
				paper.append(child)
	if _action_button.visible:
		paper.append(_action_button)
	var ring: Array[Control] = []
	ring.append_array(tabs)
	ring.append_array(_list_buttons)
	ring.append_array(paper)
	ring.append_array(bottom)
	var count := ring.size()
	for i in count:
		var control := ring[i]
		control.focus_previous = control.get_path_to(ring[(i - 1 + count) % count])
		control.focus_next = control.get_path_to(ring[(i + 1) % count])

	var head: Control = _list_buttons[0] if not _list_buttons.is_empty() else (bottom[0] if not bottom.is_empty() else null)
	var active: Control = null if forced_swap else _tab_buttons[_active_tab]
	var side: Control = paper[0] if not paper.is_empty() else null
	for i in tabs.size():
		_neighbors(tabs[i], tabs[(i - 1 + tabs.size()) % tabs.size()], tabs[(i + 1) % tabs.size()], null, head)
	var last: Control = _list_buttons.back() if not _list_buttons.is_empty() else active
	var under: Control = side if _action_button.visible else (bottom[0] if not bottom.is_empty() else null)
	var rows: Array[Button] = _list_buttons
	if _columns > 1:
		ItemViews.link_grid(rows, _columns, active, under)
		## A direita da última coluna entra no papel.
		for i in rows.size():
			if side != null and (i % _columns == _columns - 1 or i == rows.size() - 1):
				rows[i].focus_neighbor_right = rows[i].get_path_to(side)
	else:
		for i in rows.size():
			var up: Control = rows[i - 1] if i > 0 else active
			var down: Control = rows[i + 1] if i + 1 < rows.size() else under
			_neighbors(rows[i], null, side, up, down)
	var back: Control = null
	if not _list_buttons.is_empty():
		back = _list_buttons[0]
	for i in paper.size():
		var up: Control = paper[i - 1] if i > 0 else active
		var down: Control = paper[i + 1] if i + 1 < paper.size() else (bottom[0] if not bottom.is_empty() else null)
		_neighbors(paper[i], back, null, up, down)
	for i in bottom.size():
		_neighbors(bottom[i], bottom[(i - 1 + bottom.size()) % bottom.size()], bottom[(i + 1) % bottom.size()],
				paper.back() if not paper.is_empty() else last, null)

## Vizinho nulo = o foco fica onde está.
func _neighbors(control: Control, left: Control, right: Control, up: Control, down: Control) -> void:
	control.focus_neighbor_left = control.get_path_to(left if left != null else control)
	control.focus_neighbor_right = control.get_path_to(right if right != null else control)
	control.focus_neighbor_top = control.get_path_to(up if up != null else control)
	control.focus_neighbor_bottom = control.get_path_to(down if down != null else control)

func _on_scroll_gui_input(event: InputEvent) -> void:
	if not _scroll.has_focus():
		return
	var step := 0
	if event.is_action_pressed(&"ui_down", true):
		step = SCROLL_STEP
	elif event.is_action_pressed(&"ui_up", true):
		step = -SCROLL_STEP
	if step == 0:
		return
	var before := _scroll.scroll_vertical
	_scroll.scroll_vertical += step
	## Na ponta, a tecla segue para o vizinho.
	if _scroll.scroll_vertical != before:
		_scroll.accept_event()

func _on_attribute_point_chosen(creature: CreatureData, attr: CombatAttributes.AttributeType) -> void:
	creature.apply_attribute_point(attr)
	_selected_creature = creature
	_refresh()
	_focus_list(0)
