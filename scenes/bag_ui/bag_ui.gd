extends CanvasLayer

@onready var creatures_toggle_btn: Button = $Content/CreaturesToggleButton
@onready var creatures_panel: VBoxContainer = $Content/CreaturesPanel
@onready var creatures_list: VBoxContainer = $Content/CreaturesPanel/CreaturesListContainer
@onready var creature_detail_label: Label = $Content/CreaturesPanel/CreatureDetailLabel
@onready var attribute_points_container: VBoxContainer = $Content/CreaturesPanel/AttributePointsContainer
@onready var healing_label: Label = $Content/HealingLabel
@onready var general_label: Label = $Content/GeneralLabel
@onready var key_label: Label = $Content/KeyLabel
@onready var save_btn: Button = $Content/SaveButton

var save_slots_scene: PackedScene = preload("res://scenes/save_slots/save_slots.tscn")

func _ready() -> void:
	visible = false
	creatures_panel.visible = false
	creatures_toggle_btn.pressed.connect(_toggle_creatures_panel)
	save_btn.pressed.connect(_open_save_slots)

## Acesso rapido a "Salvar" sem precisar voltar ao menu principal — reaproveita
## a mesma SaveSlotsUI que o menu usa pra "Continuar", so' que em modo SAVE.
func _open_save_slots() -> void:
	var slots: SaveSlotsUI = save_slots_scene.instantiate()
	get_tree().root.add_child(slots)
	slots.open_for_save(_get_player_position)

func _get_player_position() -> Vector2:
	var player_node := get_tree().get_first_node_in_group("player")
	return player_node.position if player_node != null else Vector2.ZERO

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func open() -> void:
	_refresh()
	visible = true

func close() -> void:
	visible = false

func _toggle_creatures_panel() -> void:
	creatures_panel.visible = not creatures_panel.visible

func _refresh() -> void:
	if GameState.player == null:
		return
	var inventory: InventoryData = GameState.player.inventory

	creatures_toggle_btn.text = "Monstros Domados (%d/%d)" % [inventory.tamed_creatures.size(), InventoryData.MAX_TAMED_CREATURES]

	for child in creatures_list.get_children():
		child.queue_free()
	creature_detail_label.text = ""
	for child in attribute_points_container.get_children():
		child.queue_free()

	for creature in inventory.tamed_creatures:
		var btn := Button.new()
		btn.text = "%s (Lv %d/%d)" % [creature.creature_name, creature.level, CreatureData.MAX_LEVEL]
		if creature.pending_attribute_points > 0:
			btn.text += " [+%d ponto(s)!]" % creature.pending_attribute_points
		btn.pressed.connect(_show_creature_detail.bind(creature))
		creatures_list.add_child(btn)

	healing_label.text = _format_stack_list("ITENS DE CURA", inventory.healing_items)
	general_label.text = _format_stack_list("ITENS GERAIS", inventory.general_items)
	key_label.text = _format_stack_list("ITENS CHAVE", inventory.key_items)

func _show_creature_detail(creature: CreatureData) -> void:
	var attrs := creature.attributes
	var text := "%s — %s (Lv %d/%d)\n" % [creature.creature_name, creature.species, creature.level, CreatureData.MAX_LEVEL]

	if creature.types.is_empty():
		text += "Tipo: nenhum\n"
	else:
		var type_names: Array[String] = []
		for t in creature.types:
			type_names.append(CreatureType.type_name(t))
		text += "Tipo: %s\n" % ", ".join(type_names)

	if creature.level < CreatureData.MAX_LEVEL:
		text += "XP: %d/%d para o nivel %d\n" % [creature.current_xp, CreatureData.xp_required_for_level(creature.level + 1), creature.level + 1]
	else:
		text += "XP: nivel maximo\n"

	text += "Vida: %d/%d   Vigor: %d/%d\n" % [creature.vida.current_value, creature.vida.max_value, creature.vigor.current_value, creature.vigor.max_value]
	text += "Movimentacao: %d   Classe de Esquiva: %d   Esquivas/rodada: %d\n\n" % [creature.movement, creature.dodge_class, creature.max_dodges]
	text += "Combate: %d   Magia: %d   Conhecimento: %d   Pericia: %d\n" % [attrs.combate, attrs.magia, attrs.conhecimento, attrs.pericia]
	text += "Resistencia: %d   Carisma: %d   Fortuna: %d   Sentidos: %d\n\n" % [attrs.resistencia, attrs.carisma, attrs.fortuna, attrs.sentidos]

	if creature.attacks.is_empty():
		text += "Ataques: nenhum (so ataque basico e defender)\n"
	else:
		text += "Ataques:\n"
		for attack in creature.attacks:
			text += "  - %s\n" % attack.attack_name

	if creature.special_ability != null:
		text += "Habilidade especial: %s\n" % creature.special_ability.ability_name

	if creature.passive_trait != null:
		text += "Passiva de evolucao: %s\n" % creature.passive_trait.trait_name

	creature_detail_label.text = text

	for child in attribute_points_container.get_children():
		child.queue_free()

	if creature.pending_attribute_points > 0:
		var label := Label.new()
		label.text = "Voce tem %d ponto(s) de atributo pra distribuir:" % creature.pending_attribute_points
		attribute_points_container.add_child(label)

		for attr_name in CombatAttributes.AttributeType.keys():
			var attr: int = CombatAttributes.AttributeType[attr_name]
			var btn := Button.new()
			btn.text = "+1 %s (atual: %d)" % [attr_name.capitalize(), attrs.get_value(attr)]
			btn.disabled = attrs.get_value(attr) >= 5
			btn.pressed.connect(_on_attribute_point_chosen.bind(creature, attr))
			attribute_points_container.add_child(btn)

func _on_attribute_point_chosen(creature: CreatureData, attr: CombatAttributes.AttributeType) -> void:
	creature.apply_attribute_point(attr)
	_refresh()
	_show_creature_detail(creature)

func _format_stack_list(title: String, stacks: Array[ItemStackData]) -> String:
	var text := title + "\n"
	if stacks.is_empty():
		text += "  (vazio)\n"
	for stack in stacks:
		text += "  - %s x%d\n" % [stack.item.item_name, stack.quantity]
	return text
