extends RefCounted
## A ficha da criatura e os botões de pontos de atributo, compartilhados pela bolsa
## antiga (`bag_ui.gd`, usada no combate e no multiplayer) e pela página Bolsa do Caderno
## (Story 4.8). Só static: monta os controles dentro do container que recebe. Entra por
## preload. O `style` deixa a página do Caderno repintar em tinta sobre o papel e diminuir
## as fontes sem mexer na bolsa do combate: vazio = o visual de sempre da bolsa antiga.
##   - "ink": Color: cor do texto (ausente = a do tema).
##   - "body_size": int: fonte dos textos sem tamanho próprio (ausente = a do tema).
##   - "delta": int: soma aos tamanhos fixos da ficha (18, 15 e 13).


## Texto traduzido dentro de função static (não há tr() sem nó).
static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## Nome do custo de um golpe para a tela. O CombatController.cost_type_name()
## continua sem acento: ele é do sistema, e a tela não usa mais.
static func cost_name(cost_type: AttackData.CostType) -> String:
	match cost_type:
		AttackData.CostType.NENHUM: return _t("SHEET.COST_FREE")
		AttackData.CostType.VIGOR: return _t("RESOURCE.VIGOR")
		AttackData.CostType.MANA: return _t("RESOURCE.MANA")
		AttackData.CostType.KI: return _t("RESOURCE.KI")
		AttackData.CostType.USOS: return _t("RESOURCE.USOS")
		AttackData.CostType.RUNAS: return _t("RESOURCE.RUNAS")
		AttackData.CostType.BRUXARIAS: return _t("RESOURCE.BRUXARIAS")
		AttackData.CostType.FEITICARIAS: return _t("RESOURCE.FEITICARIAS")
	return ""


## Nome do atributo com acento ("Perícia"), pela chave ATTR.*.
static func attribute_name(attr: int) -> String:
	return _t("ATTR." + String(CombatAttributes.AttributeType.keys()[attr]))


## Aplica o estilo (cor e fonte do corpo) a um Label.
static func _style_label(label: Label, style: Dictionary, fixed_size: int = 0) -> void:
	if style.has("ink"):
		label.add_theme_color_override("font_color", style["ink"])
	if fixed_size > 0:
		label.add_theme_font_size_override("font_size", fixed_size + int(style.get("delta", 0)))
	elif style.has("body_size"):
		label.add_theme_font_size_override("font_size", int(style["body_size"]))


## Na página do Caderno o texto comprido quebra, em vez de alargar a ficha para
## fora do livro. Não vale para a grade de atributos, onde sumiria a largura.
static func _wrap(label: Label, style: Dictionary) -> void:
	if style.has("body_size"):
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## A ficha: nome, tipo, XP, estado (vida, vigor e energias), movimento, atributos, ataques,
## habilidade e passiva. `unit` só vem preenchida em combate, para os valores efetivos.
static func build_detail(parent: VBoxContainer, creature: CreatureData, unit: CombatUnit, style: Dictionary = {}) -> void:
	var header := Label.new()
	header.text = _t("SHEET.HEADER").format({"name": creature.creature_name, "species": creature.species,
		"level": creature.level, "max": CreatureData.MAX_LEVEL})
	_style_label(header, style, 18)
	_wrap(header, style)
	parent.add_child(header)

	var type_label := Label.new()
	if creature.types.is_empty():
		type_label.text = _t("SHEET.TYPE_NONE")
	else:
		var type_names: Array[String] = []
		for t in creature.types:
			## Os nomes com acento já existem nas chaves das incubadoras.
			type_names.append(_t("INCUBATOR.TYPE_%d" % t))
		type_label.text = _t("SHEET.TYPE").format({"types": ", ".join(type_names)})
	_style_label(type_label, style)
	_wrap(type_label, style)
	parent.add_child(type_label)

	var xp_label := Label.new()
	if creature.level < CreatureData.MAX_LEVEL:
		xp_label.text = _t("SHEET.XP").format({"xp": creature.current_xp,
			"next": CreatureData.xp_required_for_level(creature.level + 1), "level": creature.level + 1})
	else:
		xp_label.text = _t("SHEET.XP_MAX")
	_style_label(xp_label, style)
	_wrap(xp_label, style)
	parent.add_child(xp_label)

	_add_section_header(parent, _t("SHEET.STATE"), style)
	_add_stat_bar(parent, _t("RESOURCE.VIDA"), creature.vida, 0, style)
	var vigor_reserve := unit.reserve_total(EffectCatalog.Kind.SOBREVIGOR) if unit != null else 0
	_add_stat_bar(parent, _t("RESOURCE.VIGOR"), creature.vigor, vigor_reserve, style)
	## So' mostra os poois de energia que a criatura realmente usa (max > 0) —
	## a maioria fica zerada (ver EnergyPool), listar todo mundo so' poluiria.
	for pool_name in ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]:
		var stat: Stat = creature.energia.get(pool_name)
		var reserve := 0
		if pool_name == "mana" and unit != null:
			reserve = unit.reserve_total(EffectCatalog.Kind.SOBREMANA)
		if stat != null and (stat.max_value > 0 or reserve > 0):
			_add_stat_bar(parent, _t("RESOURCE." + pool_name.to_upper()), stat, reserve, style)

	var combat_stats := Label.new()
	var movement_text := str(creature.movement)
	var dodges_text := str(creature.max_dodges)
	if unit != null:
		movement_text = effective_text(unit.effective_movement(), creature.movement)
		dodges_text = effective_text(unit.effective_max_dodges(), creature.max_dodges)
	combat_stats.text = _t("SHEET.STATS").format({"move": movement_text, "dodge": creature.dodge_class, "dodges": dodges_text})
	_style_label(combat_stats, style)
	_wrap(combat_stats, style)
	parent.add_child(combat_stats)

	_add_section_header(parent, _t("SHEET.ATTRIBUTES"), style)
	var attrs_grid := GridContainer.new()
	attrs_grid.columns = 2
	attrs_grid.add_theme_constant_override("h_separation", 24)
	parent.add_child(attrs_grid)
	for attr_name in CombatAttributes.AttributeType.keys():
		var attr: int = CombatAttributes.AttributeType[attr_name]
		var value := creature.attributes.get_value(attr)
		var attr_lbl := Label.new()
		attr_lbl.text = "%s: %s" % [attribute_name(attr), ("+%d" % value) if value >= 0 else str(value)]
		## Na inspeção em luta vale o número que a regra usa (equipamento e
		## modificadores); fora dela a ficha mostra o atributo base.
		if unit != null and unit.get_attribute(attr) != value:
			attr_lbl.text = "%s: %s" % [attribute_name(attr), effective_text(unit.get_attribute(attr), value)]
		_style_label(attr_lbl, style)
		attrs_grid.add_child(attr_lbl)

	_add_section_header(parent, _t("SHEET.ATTACKS"), style)
	if creature.attacks.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = _t("SHEET.NO_ATTACKS")
		_style_label(none_lbl, style)
		parent.add_child(none_lbl)
	else:
		for attack in creature.attacks:
			var kind_name := _t("SHEET.KIND_TECHNIQUE" if attack.kind == AttackData.AttackKind.TECNICA else "SHEET.KIND_MAGIC")
			var attack_lbl := Label.new()
			attack_lbl.text = _t("SHEET.ATTACK_ROW").format({"name": attack.attack_name, "kind": kind_name,
				"cost": cost_name(attack.cost_type), "amount": attack.cost_amount})
			_style_label(attack_lbl, style)
			_wrap(attack_lbl, style)
			parent.add_child(attack_lbl)

	if creature.special_ability != null:
		var ability_lbl := Label.new()
		ability_lbl.text = _t("SHEET.ABILITY").format({"name": creature.special_ability.ability_name})
		_style_label(ability_lbl, style)
		parent.add_child(ability_lbl)

	if creature.passive_trait != null:
		var passive_lbl := Label.new()
		passive_lbl.text = _t("SHEET.PASSIVE").format({"name": creature.passive_trait.trait_name})
		_style_label(passive_lbl, style)
		parent.add_child(passive_lbl)


## Os botões "+1 atributo" dos pontos pendentes da criatura. `on_chosen` recebe
## (creature, attr) quando um é escolhido. `button_factory` (opcional) cria cada botão
## (a página do Caderno passa o `make_button` dele, com o anel de foco e o clique
## direito); sem ela, um Button comum. Devolve os botões, para quem monta o foco.
static func build_points(parent: VBoxContainer, creature: CreatureData, on_chosen: Callable,
		style: Dictionary = {}, button_factory: Callable = Callable()) -> Array[Button]:
	var buttons: Array[Button] = []
	if creature.pending_attribute_points <= 0:
		return buttons
	var label := Label.new()
	label.text = _t("SHEET.POINTS_PROMPT").format({"n": creature.pending_attribute_points})
	_style_label(label, style)
	if style.has("body_size"):
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

	for attr_name in CombatAttributes.AttributeType.keys():
		var attr: int = CombatAttributes.AttributeType[attr_name]
		var text := _t("SHEET.POINT_BUTTON").format({"attr": attribute_name(attr), "value": creature.attributes.get_value(attr)})
		var btn: Button = button_factory.call(text) if button_factory.is_valid() else Button.new()
		btn.text = text
		btn.disabled = creature.attributes.get_value(attr) >= 5
		btn.pressed.connect(on_chosen.bind(creature, attr))
		parent.add_child(btn)
		buttons.append(btn)
	return buttons


## "4 (3 +1)" quando ha bonus/penalidade; so' "3" quando efetivo == base.
static func effective_text(effective: int, base: int) -> String:
	if effective == base:
		return str(base)
	var delta := effective - base
	return "%d (%d %s%d)" % [effective, base, "+" if delta > 0 else "-", absi(delta)]


static func _add_section_header(parent: VBoxContainer, text: String, style: Dictionary) -> void:
	var lbl := Label.new()
	lbl.text = text
	_style_label(lbl, style, 15)
	parent.add_child(lbl)


## Numero exato (current/max) acima de uma barra — a ProgressBar sozinha so'
## daria a fracao, e "estado atual" pede o valor certo, nao so' aproximado.
static func _add_stat_bar(parent: VBoxContainer, label_text: String, stat: Stat, reserve: int, style: Dictionary) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var lbl := Label.new()
	lbl.text = _t("SHEET.STAT_BAR").format({"label": label_text, "current": stat.current_value, "max": stat.max_value})
	if reserve > 0:
		lbl.text += _t("SHEET.RESERVE").format({"n": reserve})
	_style_label(lbl, style, 13)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(stat.max_value, 1)
	bar.value = stat.current_value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	row.add_child(bar)

	parent.add_child(row)
