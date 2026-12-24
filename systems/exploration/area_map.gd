class_name AreaMap
extends RefCounted
## Revelar uma área com o item de mapa (Story 5.1, FR44): abre a névoa dela para
## sempre. O mapa não é gasto. Só static e sem nó: a bolsa chama `use`, e a
## região escuta `GameEvents.area_revealed`.


## A área que o item revela; &"" se ele não é um mapa.
static func area_of(item: ItemData) -> StringName:
	var key_item := item as KeyItemData
	return key_item.reveals_area if key_item != null else &""


static func is_revealed(data: PlayerData, area: StringName) -> bool:
	return data != null and data.revealed_areas.has(area)


## Revela a área do mapa, se o jogador o tem. False sem efeito: não é mapa, o
## jogador não o tem ou a área já está revelada.
static func use(data: PlayerData, item: ItemData) -> bool:
	var area := area_of(item)
	if area == &"" or data == null or data.inventory == null or data.inventory.count_of(item) < 1:
		return false
	if is_revealed(data, area):
		return false
	data.revealed_areas.append(area)
	GameEvents.area_revealed.emit(area)
	return true
