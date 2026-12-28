extends CanvasLayer

## Bolsa em abas por compartimento (Criaturas / Cura / Gerais / Chave) — so'
## uma aba visivel por vez, com destaque de cor na aba ativa. Cada
## criatura/item aparece com um icone (creature.portrait, ou item.icon do
## pack em res://tiles/) em vez de so' texto puro.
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
var _content: VBoxContainer
var _scroll: ScrollContainer
## Quanto cima/baixo rolam a ficha com a rolagem focada.
const SCROLL_STEP := 32
const ArtLibrary := preload("res://common/art_library.gd")
const CREATURE_ICON_SCALE := 2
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
## Icones de reserva quando a criatura/item nao tem um proprio definido —
## dois diferentes so' pra dar uma dica visual do "tipo" mesmo sem arte real.
const FALLBACK_ITEM_ICON_PATH := "res://tiles/pouch_LVL_01.png"
const FALLBACK_CREATURE_ICON_PATH := "res://tiles/eyeball_01.png"

## Tela do repertório do aluno (Story 2.6): aberta pelo botão "Repertório",
## só fora de combate e com aluno.
const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
## A ficha da criatura e os pontos de atributo, comuns a esta bolsa e ao Caderno.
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

var _fallback_item_icon: Texture2D
var _fallback_creature_icon: Texture2D

func _ready() -> void:
	visible = false
	_fallback_item_icon = load(FALLBACK_ITEM_ICON_PATH) as Texture2D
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
	_fit_to_screen()
	_refresh()
	visible = true

## Em combat_mode isso e' sempre uma instancia descartavel criada so' pra
## esse dialog (ver combat.gd:_open_combat_bag) — se liberta sozinha ao
## fechar. A bolsa persistente do overworld (combat_mode=false) so' esconde.
func close() -> void:
	visible = false
	## A tela do repertório é uma CanvasLayer própria: fecha junto, sem aplicar.
	if _repertoire_ui != null and _repertoire_ui.is_open():
		_repertoire_ui.cancel()
	if combat_mode:
		queue_free()

## Numa janela baixa (640×360) a lista encolhe para o título e as abas não saírem
## da tela; em 1152×648 nada muda.
func _fit_to_screen() -> void:
	var height := get_viewport().get_visible_rect().size.y
	var half := minf(280.0, height / 2.0 - 8.0)
	_content.offset_top = -half
	_content.offset_bottom = half
	_scroll.custom_minimum_size.y = minf(380.0, height - 110.0)

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.scrim(0.93)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var content := VBoxContainer.new()
	_content = content
	content.anchor_left = 0.5
	content.anchor_top = 0.5
	content.anchor_right = 0.5
	content.anchor_bottom = 0.5
	content.offset_left = -280.0
	content.offset_top = -280.0
	content.offset_right = 280.0
	content.offset_bottom = 280.0
	add_child(content)

	_title_label = Label.new()
	_title_label.text = tr("BAG.TITLE")
	_title_label.theme_type_variation = UiTheme.LABEL_TITLE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_title_label)

	_tab_bar = HBoxContainer.new()
	content.add_child(_tab_bar)
	for tab in [Tab.CREATURES, Tab.HEALING, Tab.GENERAL, Tab.KEY]:
		_add_tab_button(_tab_bar, tab)

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(560, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.draw_focus_border = true
	scroll.gui_input.connect(_on_scroll_gui_input)
	content.add_child(scroll)

	_content_container = VBoxContainer.new()
	_content_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content_container)

	_bottom_row = HBoxContainer.new()
	content.add_child(_bottom_row)

	## Story 2.6: o repertório só se escolhe fora de combate (a regra "só na
	## escola" é do Epic 4). Visibilidade atualizada em open().
	_repertoire_button = Button.new()
	_repertoire_button.name = "RepertoireButton"
	_repertoire_button.text = tr("REPERTOIRE.OPEN")
	_repertoire_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_repertoire_button.visible = false
	_repertoire_button.pressed.connect(open_repertoire)
	_bottom_row.add_child(_repertoire_button)

	var close_btn := Button.new()
	close_btn.text = tr("COMMON.CLOSE")
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(close)
	_bottom_row.add_child(close_btn)

func _add_tab_button(parent: HBoxContainer, tab: Tab) -> void:
	var btn := Button.new()
	btn.text = tr(TAB_LABEL_KEYS[tab])
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	## Listas têm botões próprios: só a ficha pede foco na rolagem.
	_scroll.focus_mode = Control.FOCUS_NONE
	var inventory := combat_inventory
	if inventory == null:
		if GameState.player == null:
			return
		inventory = GameState.player.inventory

	for tab in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tab]
		btn.theme_type_variation = UiTheme.BUTTON_TAB_ACTIVE if tab == _active_tab else UiTheme.BUTTON_TAB
		btn.disabled = tab == _active_tab

	for child in _content_container.get_children():
		child.queue_free()

	match _active_tab:
		Tab.CREATURES:
			_build_creatures_tab(inventory)
		Tab.HEALING:
			_build_item_tab(inventory.healing_items)
		Tab.GENERAL:
			_build_item_tab(inventory.general_items)
		Tab.KEY:
			_build_item_tab(inventory.key_items)

func _make_row_button(icon: Texture2D, label: String) -> Button:
	var btn := Button.new()
	btn.icon = icon
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 28)
	btn.add_theme_constant_override("icon_max_width", 24)
	## Nome longo quebra a linha em vez de alargar a lista.
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return btn

func _item_icon(item: ItemData) -> Texture2D:
	if item != null and item.icon != null:
		return item.icon
	return _fallback_item_icon

func _creature_icon(creature: CreatureData) -> Texture2D:
	var art := ArtLibrary.creature_icon(creature, CREATURE_ICON_SCALE)
	if art != null:
		return art
	if creature.portrait != null:
		return creature.portrait
	return _fallback_creature_icon

func _build_creatures_tab(inventory: InventoryData) -> void:
	var header := Label.new()
	header.text = tr("BAG_PAGE.TEAM").format({"n": inventory.tamed_creatures.size(), "max": InventoryData.MAX_TAMED_CREATURES})
	_content_container.add_child(header)

	for creature in inventory.tamed_creatures:
		var points := ""
		if creature.pending_attribute_points > 0 and combat_inventory == null:
			points = tr("BAG_PAGE.POINTS").format({"n": creature.pending_attribute_points})
		var label := tr("BAG_PAGE.CREATURE_ROW").format({"name": creature.creature_name,
			"level": creature.level, "max": CreatureData.MAX_LEVEL, "points": points})
		if combat_mode and not creature.is_alive():
			label += tr("BAG.TAG_FAINTED")
		elif combat_mode and creatures_out.has(creature):
			label += tr("BAG.TAG_OUT")
		elif combat_mode and creature == active_combat_creature:
			label += tr("BAG.TAG_ACTIVE")
		var btn := _make_row_button(_creature_icon(creature), label)
		if ArtLibrary.of_creature(creature) != null:
			## Ícone da arte no tamanho exato: encolher torceria os pixels.
			btn.add_theme_constant_override("icon_max_width", ArtLibrary.FRAME * CREATURE_ICON_SCALE)
		btn.pressed.connect(_show_creature_detail.bind(creature))
		_content_container.add_child(btn)

		## So' quem esta no banco (nao a que esta lutando agora) E viva ganha
		## o botao de troca — criatura caida nao pode entrar em campo (o
		## combate tambem rejeita, ver CombatController.replace_player_creature).
		if combat_mode and bench_creatures.has(creature) and creature.is_alive() and not creatures_out.has(creature):
			var swap_btn := Button.new()
			swap_btn.text = tr("STABLE.SWAP").format({"name": creature.creature_name})
			swap_btn.pressed.connect(_on_creature_swap_pressed.bind(creature))
			_content_container.add_child(swap_btn)

	_creature_detail_container = VBoxContainer.new()
	_content_container.add_child(_creature_detail_container)

	_attribute_points_container = VBoxContainer.new()
	_content_container.add_child(_attribute_points_container)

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
	if stacks.is_empty():
		var empty_label := Label.new()
		empty_label.text = tr("COMMON.EMPTY")
		_content_container.add_child(empty_label)
		return

	for stack in stacks:
		var btn := _make_row_button(_item_icon(stack.item), tr("BAG_PAGE.ITEM_ROW").format({"name": stack.item.item_name, "n": stack.quantity}))
		## So' itens de CURA sao clicaveis em combat_mode (ver item_use_requested)
		## — gerais/chave continuam so' informativos, mesmo durante um combate.
		if not items_allowed:
			btn.disabled = true
			btn.draw.connect(_strike_through.bind(btn))
		elif combat_mode and stack.item is HealingItemData:
			btn.pressed.connect(_on_item_row_pressed.bind(stack))
		_content_container.add_child(btn)

## O Button não tem texto riscado: o risco é desenhado por cima da linha, do
## ícone ao fim do texto.
func _strike_through(btn: Button) -> void:
	var font := btn.get_theme_font("font")
	var font_size := btn.get_theme_font_size("font_size")
	var width := font.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var icon_width := btn.get_theme_constant("icon_max_width") + btn.get_theme_constant("h_separation")
	var left := btn.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	var y := btn.size.y / 2.0
	btn.draw_line(Vector2(left, y), Vector2(minf(left + icon_width + width + 4.0, btn.size.x - left), y), T.MUTED, 2.0)

func _on_item_row_pressed(stack: ItemStackData) -> void:
	item_use_requested.emit(stack)

func _on_creature_swap_pressed(creature: CreatureData) -> void:
	creature_swap_requested.emit(creature)

func _show_creature_detail(creature: CreatureData) -> void:
	_selected_creature = creature
	for child in _creature_detail_container.get_children():
		child.queue_free()

	## Unidade de combate SO' quando a criatura detalhada e' a que esta lutando
	## agora — banco e overworld mostram o valor base.
	var unit: CombatUnit = null
	if combat_mode and active_combat_unit != null and active_combat_unit.creature == creature:
		unit = active_combat_unit
	## A ficha e os botoes de pontos moram em creature_sheet.gd (a pagina Bolsa do
	## Caderno usa os mesmos).
	CreatureSheet.build_detail(_creature_detail_container, creature, unit)
	_link_detail_scroll()

	for child in _attribute_points_container.get_children():
		child.queue_free()
	if combat_inventory != null:
		return
	CreatureSheet.build_points(_attribute_points_container, creature, _on_attribute_point_chosen)

## A ficha é comprida e quase toda só texto: a própria rolagem ganha foco (sobe
## a partir dos botões de baixo) e cima/baixo rolam até a ponta.
func _link_detail_scroll() -> void:
	_scroll.focus_mode = Control.FOCUS_ALL
	for button: Control in _bottom_row.get_children():
		button.focus_neighbor_top = button.get_path_to(_scroll)
		_scroll.focus_neighbor_bottom = _scroll.get_path_to(button)
	_scroll.focus_neighbor_top = _scroll.get_path_to(_tab_buttons[_active_tab])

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
