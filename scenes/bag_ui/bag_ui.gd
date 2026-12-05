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

const TAB_LABELS := {
	Tab.CREATURES: "Criaturas",
	Tab.HEALING: "Cura",
	Tab.GENERAL: "Gerais",
	Tab.KEY: "Chave",
}

const ACTIVE_TAB_COLOR := Color(1.0, 0.85, 0.4)
const INACTIVE_TAB_COLOR := Color(0.75, 0.75, 0.75)
## Icones de reserva quando a criatura/item nao tem um proprio definido —
## dois diferentes so' pra dar uma dica visual do "tipo" mesmo sem arte real.
const FALLBACK_ITEM_ICON_PATH := "res://tiles/pouch_LVL_01.png"
const FALLBACK_CREATURE_ICON_PATH := "res://tiles/eyeball_01.png"

var save_slots_scene: PackedScene = preload("res://scenes/save_slots/save_slots.tscn")
## Tela do repertório do aluno (Story 2.6): aberta pelo botão "Repertório",
## só fora de combate e com aluno.
const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")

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
	_title_label.text = "Escolha a proxima criatura" if forced_swap else "BOLSA"
	_tab_bar.visible = not forced_swap
	_bottom_row.visible = not forced_swap
	_repertoire_button.visible = _can_open_repertoire()
	if forced_swap:
		_active_tab = Tab.CREATURES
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

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0, 0, 0, 0.6)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var content := VBoxContainer.new()
	content.anchor_left = 0.5
	content.anchor_top = 0.5
	content.anchor_right = 0.5
	content.anchor_bottom = 0.5
	content.offset_left = -290.0
	content.offset_top = -280.0
	content.offset_right = 290.0
	content.offset_bottom = 280.0
	content.add_theme_constant_override("separation", 10)
	add_child(content)

	_title_label = Label.new()
	_title_label.text = "BOLSA"
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_title_label)

	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 4)
	content.add_child(_tab_bar)
	for tab in [Tab.CREATURES, Tab.HEALING, Tab.GENERAL, Tab.KEY]:
		_add_tab_button(_tab_bar, tab)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)

	_content_container = VBoxContainer.new()
	_content_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_container.add_theme_constant_override("separation", 6)
	scroll.add_child(_content_container)

	_bottom_row = HBoxContainer.new()
	_bottom_row.add_theme_constant_override("separation", 8)
	content.add_child(_bottom_row)

	var save_btn := Button.new()
	save_btn.text = "Salvar Jogo"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(_open_save_slots)
	_bottom_row.add_child(save_btn)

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
	close_btn.text = "Fechar"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(close)
	_bottom_row.add_child(close_btn)

func _add_tab_button(parent: HBoxContainer, tab: Tab) -> void:
	var btn := Button.new()
	btn.text = TAB_LABELS[tab]
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(_on_tab_pressed.bind(tab))
	parent.add_child(btn)
	_tab_buttons[tab] = btn

func _on_tab_pressed(tab: Tab) -> void:
	_active_tab = tab
	_refresh()

## Botão "Repertório": só na bolsa do overworld (não na do combate), com aluno
## e fora de luta (repertório travado).
func _can_open_repertoire() -> bool:
	if combat_mode or forced_swap or GameState.player == null or GameState.player.student == null:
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

## Acesso rapido a "Salvar" sem precisar voltar ao menu principal — reaproveita
## a mesma SaveSlotsUI que o menu usa pra "Continuar", so' que em modo SAVE.
func _open_save_slots() -> void:
	var slots: SaveSlotsUI = save_slots_scene.instantiate()
	get_tree().root.add_child(slots)
	slots.open_for_save(_get_player_position)

func _get_player_position() -> Vector2:
	var player_node := get_tree().get_first_node_in_group("player")
	return player_node.position if player_node != null else Vector2.ZERO

func _refresh() -> void:
	if GameState.player == null:
		return

	for tab in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tab]
		btn.add_theme_color_override("font_color", ACTIVE_TAB_COLOR if tab == _active_tab else INACTIVE_TAB_COLOR)
		btn.disabled = tab == _active_tab

	for child in _content_container.get_children():
		child.queue_free()

	var inventory: InventoryData = GameState.player.inventory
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
	btn.custom_minimum_size = Vector2(0, 44)
	btn.add_theme_constant_override("icon_max_width", 32)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return btn

func _item_icon(item: ItemData) -> Texture2D:
	if item != null and item.icon != null:
		return item.icon
	return _fallback_item_icon

func _creature_icon(creature: CreatureData) -> Texture2D:
	if creature.portrait != null:
		return creature.portrait
	return _fallback_creature_icon

func _build_creatures_tab(inventory: InventoryData) -> void:
	var header := Label.new()
	header.text = "Monstros Domados (%d/%d)" % [inventory.tamed_creatures.size(), InventoryData.MAX_TAMED_CREATURES]
	_content_container.add_child(header)

	for creature in inventory.tamed_creatures:
		var label := "%s (Lv %d/%d)" % [creature.creature_name, creature.level, CreatureData.MAX_LEVEL]
		if creature.pending_attribute_points > 0:
			label += " [+%d ponto(s)!]" % creature.pending_attribute_points
		if combat_mode and not creature.is_alive():
			label += " [sem forcas]"
		elif combat_mode and creatures_out.has(creature):
			label += " [fora da luta]"
		elif combat_mode and creature == active_combat_creature:
			label += " [lutando agora]"
		var btn := _make_row_button(_creature_icon(creature), label)
		btn.pressed.connect(_show_creature_detail.bind(creature))
		_content_container.add_child(btn)

		## So' quem esta no banco (nao a que esta lutando agora) E viva ganha
		## o botao de troca — criatura caida nao pode entrar em campo (o
		## combate tambem rejeita, ver CombatController.replace_player_creature).
		if combat_mode and bench_creatures.has(creature) and creature.is_alive() and not creatures_out.has(creature):
			var swap_btn := Button.new()
			swap_btn.text = "Trocar por %s" % creature.creature_name
			swap_btn.pressed.connect(_on_creature_swap_pressed.bind(creature))
			_content_container.add_child(swap_btn)

	_creature_detail_container = VBoxContainer.new()
	_creature_detail_container.add_theme_constant_override("separation", 4)
	_content_container.add_child(_creature_detail_container)

	_attribute_points_container = VBoxContainer.new()
	_attribute_points_container.add_theme_constant_override("separation", 4)
	_content_container.add_child(_attribute_points_container)

	if _selected_creature != null and inventory.tamed_creatures.has(_selected_creature):
		_show_creature_detail(_selected_creature)

func _build_item_tab(stacks: Array[ItemStackData]) -> void:
	if stacks.is_empty():
		var empty_label := Label.new()
		empty_label.text = "(vazio)"
		_content_container.add_child(empty_label)
		return

	for stack in stacks:
		var btn := _make_row_button(_item_icon(stack.item), "%s x%d" % [stack.item.item_name, stack.quantity])
		## So' itens de CURA sao clicaveis em combat_mode (ver item_use_requested)
		## — gerais/chave continuam so' informativos, mesmo durante um combate.
		if combat_mode and stack.item is HealingItemData:
			btn.pressed.connect(_on_item_row_pressed.bind(stack))
		_content_container.add_child(btn)

func _on_item_row_pressed(stack: ItemStackData) -> void:
	item_use_requested.emit(stack)

func _on_creature_swap_pressed(creature: CreatureData) -> void:
	creature_swap_requested.emit(creature)

func _show_creature_detail(creature: CreatureData) -> void:
	_selected_creature = creature
	for child in _creature_detail_container.get_children():
		child.queue_free()

	var header := Label.new()
	header.text = "%s — %s (Lv %d/%d)" % [creature.creature_name, creature.species, creature.level, CreatureData.MAX_LEVEL]
	header.add_theme_font_size_override("font_size", 18)
	_creature_detail_container.add_child(header)

	var type_label := Label.new()
	if creature.types.is_empty():
		type_label.text = "Tipo: nenhum"
	else:
		var type_names: Array[String] = []
		for t in creature.types:
			type_names.append(CreatureType.type_name(t))
		type_label.text = "Tipo: %s" % ", ".join(type_names)
	_creature_detail_container.add_child(type_label)

	var xp_label := Label.new()
	if creature.level < CreatureData.MAX_LEVEL:
		xp_label.text = "XP: %d/%d para o nivel %d" % [creature.current_xp, CreatureData.xp_required_for_level(creature.level + 1), creature.level + 1]
	else:
		xp_label.text = "XP: nivel maximo"
	_creature_detail_container.add_child(xp_label)

	## Unidade de combate SO' quando a criatura detalhada e' a que esta lutando
	## agora — banco e overworld mostram o valor base.
	var unit: CombatUnit = null
	if combat_mode and active_combat_unit != null and active_combat_unit.creature == creature:
		unit = active_combat_unit

	_add_section_header(_creature_detail_container, "Estado atual")
	_add_stat_bar(_creature_detail_container, "Vida", creature.vida)
	var vigor_reserve := unit.reserve_total(EffectCatalog.Kind.SOBREVIGOR) if unit != null else 0
	_add_stat_bar(_creature_detail_container, "Vigor", creature.vigor, vigor_reserve)
	## So' mostra os poois de energia que a criatura realmente usa (max > 0) —
	## a maioria fica zerada (ver EnergyPool), listar todo mundo so' poluiria.
	for pool_name in ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]:
		var stat: Stat = creature.energia.get(pool_name)
		var reserve := 0
		if pool_name == "mana" and unit != null:
			reserve = unit.reserve_total(EffectCatalog.Kind.SOBREMANA)
		if stat != null and (stat.max_value > 0 or reserve > 0):
			_add_stat_bar(_creature_detail_container, pool_name.capitalize(), stat, reserve)

	var combat_stats := Label.new()
	var movement_text := str(creature.movement)
	var dodges_text := str(creature.max_dodges)
	if unit != null:
		movement_text = _effective_text(unit.effective_movement(), creature.movement)
		dodges_text = _effective_text(unit.effective_max_dodges(), creature.max_dodges)
	combat_stats.text = "Movimentacao: %s   Classe de Esquiva: %d   Esquivas/rodada: %s" % [movement_text, creature.dodge_class, dodges_text]
	_creature_detail_container.add_child(combat_stats)

	_add_section_header(_creature_detail_container, "Atributos")
	var attrs_grid := GridContainer.new()
	attrs_grid.columns = 2
	attrs_grid.add_theme_constant_override("h_separation", 24)
	_creature_detail_container.add_child(attrs_grid)
	for attr_name in CombatAttributes.AttributeType.keys():
		var attr: int = CombatAttributes.AttributeType[attr_name]
		var value := creature.attributes.get_value(attr)
		var attr_lbl := Label.new()
		attr_lbl.text = "%s: %s" % [attr_name.capitalize(), ("+%d" % value) if value >= 0 else str(value)]
		attrs_grid.add_child(attr_lbl)

	_add_section_header(_creature_detail_container, "Ataques")
	if creature.attacks.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "Nenhum (so ataque basico e defender)"
		_creature_detail_container.add_child(none_lbl)
	else:
		for attack in creature.attacks:
			var kind_name := "Tecnica" if attack.kind == AttackData.AttackKind.TECNICA else "Magica"
			var cost_name: String = AttackData.CostType.keys()[attack.cost_type].capitalize()
			var attack_lbl := Label.new()
			attack_lbl.text = "  - %s [%s] (%s %d)" % [attack.attack_name, kind_name, cost_name, attack.cost_amount]
			_creature_detail_container.add_child(attack_lbl)

	if creature.special_ability != null:
		var ability_lbl := Label.new()
		ability_lbl.text = "Habilidade especial: %s" % creature.special_ability.ability_name
		_creature_detail_container.add_child(ability_lbl)

	if creature.passive_trait != null:
		var passive_lbl := Label.new()
		passive_lbl.text = "Passiva de evolucao: %s" % creature.passive_trait.trait_name
		_creature_detail_container.add_child(passive_lbl)

	for child in _attribute_points_container.get_children():
		child.queue_free()

	if creature.pending_attribute_points > 0:
		var label := Label.new()
		label.text = "Voce tem %d ponto(s) de atributo pra distribuir:" % creature.pending_attribute_points
		_attribute_points_container.add_child(label)

		for attr_name in CombatAttributes.AttributeType.keys():
			var attr: int = CombatAttributes.AttributeType[attr_name]
			var btn := Button.new()
			btn.text = "+1 %s (atual: %d)" % [attr_name.capitalize(), creature.attributes.get_value(attr)]
			btn.disabled = creature.attributes.get_value(attr) >= 5
			btn.pressed.connect(_on_attribute_point_chosen.bind(creature, attr))
			_attribute_points_container.add_child(btn)

func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 15)
	parent.add_child(lbl)

## Numero exato (current/max) acima de uma barra — a ProgressBar sozinha so'
## daria a fracao, e "estado atual" pede o valor certo, nao so' aproximado.
func _add_stat_bar(parent: VBoxContainer, label_text: String, stat: Stat, reserve: int = 0) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var lbl := Label.new()
	lbl.text = "%s: %d/%d" % [label_text, stat.current_value, stat.max_value]
	if reserve > 0:
		lbl.text += " (+%d reserva)" % reserve
	lbl.add_theme_font_size_override("font_size", 13)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(stat.max_value, 1)
	bar.value = stat.current_value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	row.add_child(bar)

	parent.add_child(row)

## "4 (3 +1)" quando ha bonus/penalidade; so' "3" quando efetivo == base.
func _effective_text(effective: int, base: int) -> String:
	if effective == base:
		return str(base)
	var delta := effective - base
	return "%d (%d %s%d)" % [effective, base, "+" if delta > 0 else "-", absi(delta)]

func _on_attribute_point_chosen(creature: CreatureData, attr: CombatAttributes.AttributeType) -> void:
	creature.apply_attribute_point(attr)
	_selected_creature = creature
	_refresh()
