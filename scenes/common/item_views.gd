extends RefCounted
## As peças comuns às duas mochilas (a do Caderno e a do combate, Story 9.6): a
## casa da grade, os detalhes do item em foco e o foco em grade. O desenho vem
## sempre do item_icon. Só static; entra por preload.

const Loc := preload("res://common/loc.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")

## Largura e altura mínimas de uma casa: o desenho de 24 e a quantidade embaixo.
const CELL := Vector2(40, 42)
const SEPARATION := 4
## Na ordem de HealingItemData.Target.
const RESOURCE_KEYS: Array[String] = ["RESOURCE.VIDA", "RESOURCE.VIGOR", "RESOURCE.ENERGY"]


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## Transforma `button` na casa do item: desenho em cima, quantidade embaixo. O
## nome fica nos detalhes (e no `item_id` do meta, para quem procura a casa).
static func make_cell(button: Button, item: ItemData, quantity: int) -> void:
	button.text = _t("BACKPACK.QUANTITY").format({"n": quantity})
	ItemIcon.apply(button, ItemIcon.of(item))
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size = CELL
	button.theme_type_variation = UiTheme.BUTTON_CELL
	button.set_meta(&"item_id", item.id)


## Quantas casas cabem lado a lado em `width`.
static func columns_for(width: float) -> int:
	return maxi(1, int((width + SEPARATION) / (CELL.x + SEPARATION)))


static func grid(columns: int) -> GridContainer:
	var result := GridContainer.new()
	result.columns = columns
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.add_theme_constant_override("h_separation", SEPARATION)
	result.add_theme_constant_override("v_separation", SEPARATION)
	return result


## O que o item faz, em uma linha; vazio para quem a descrição já basta.
static func effect_text(item: ItemData) -> String:
	if item.has_method("summary"):
		return String(item.call("summary"))
	var healing := item as HealingItemData
	if healing == null or healing.effect == null or healing.effect.effect_type != EffectData.EffectType.CURA:
		return ""
	var key := "BACKPACK.EFFECT_DICE" if healing.effect.uses_dice else "BACKPACK.EFFECT_FIXED"
	return _t(key).format({"n": healing.effect.magnitude,
			"resource": _t(RESOURCE_KEYS[healing.target])})


## Desenho, nome, quantidade, descrição e efeito dentro de `parent`.
static func build_detail(parent: VBoxContainer, item: ItemData, quantity: int) -> void:
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(header)
	var icon := ItemIcon.rect(ItemIcon.of(item))
	icon.name = "DetailIcon"
	header.add_child(icon)
	var title := _line(_t("BAG_PAGE.ITEM_ROW").format({"name": Loc.t(item.item_name), "n": quantity}), UiTheme.LABEL_ACCENT)
	title.name = "DetailName"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if not item.description.is_empty():
		parent.add_child(_line(Loc.t(item.description), &""))
	var effect := effect_text(item)
	if effect != "":
		parent.add_child(_line(effect, UiTheme.LABEL_MUTED))


static func _line(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Foco em grade: esquerda e direita na linha, cima e baixo na coluna. As bordas
## levam a `above` / `below` (se houver) ou ficam paradas; o foco não escapa.
static func link_grid(cells: Array[Button], columns: int, above: Control = null, below: Control = null) -> void:
	var count := cells.size()
	for i in count:
		var cell := cells[i]
		var self_path := cell.get_path_to(cell)
		var column := i % columns
		cell.focus_neighbor_left = cell.get_path_to(cells[i - 1]) if column > 0 else self_path
		cell.focus_neighbor_right = cell.get_path_to(cells[i + 1]) if column < columns - 1 and i + 1 < count else self_path
		var up: Control = cells[i - columns] if i - columns >= 0 else above
		var down: Control = cells[i + columns] if i + columns < count else below
		cell.focus_neighbor_top = cell.get_path_to(up) if up != null else self_path
		cell.focus_neighbor_bottom = cell.get_path_to(down) if down != null else self_path
		cell.focus_previous = cell.get_path_to(cells[(i - 1 + count) % count])
		cell.focus_next = cell.get_path_to(cells[(i + 1) % count])
