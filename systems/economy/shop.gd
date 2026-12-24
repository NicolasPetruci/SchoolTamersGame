class_name Shop
extends RefCounted
## Loja do Teo (Story 4.9): estoque, preços e a compra. Só static; o estoque e os
## preços vêm do BalanceConfig, e a cobrança é do autoload Economy. Não há venda.

const ERR_NO_COINS := "SHOP.ERR_NO_COINS"
const ERR_OWNED := "SHOP.ERR_OWNED"
const ERR_STACK_FULL := "SHOP.ERR_STACK_FULL"
const ERR_NOT_SOLD := "SHOP.ERR_NOT_SOLD"

## Seções na ordem da tela; "basics" recebe os adornos e o que não tiver seção.
const SECTION_IDS: Array[StringName] = [&"food", &"drinks", &"potions", &"maps", &"basics"]


## [{title_key: String, item_ids: Array[StringName]}], só com o que está à venda;
## seção vazia não entra.
static func sections() -> Array[Dictionary]:
	var config := BalanceConfig.current()
	var by_section := {}
	for section in SECTION_IDS:
		by_section[section] = [] as Array[StringName]
	for key in config.shop_prices:
		var id := StringName(key)
		var section := StringName(config.shop_categories.get(id, &"basics"))
		if price_of(id) > 0:
			by_section[section if by_section.has(section) else &"basics"].append(id)
	for id in config.shop_adornments:
		if price_of(id) > 0 and not by_section[&"basics"].has(id):
			by_section[&"basics"].append(id)
	var result: Array[Dictionary] = []
	for section in SECTION_IDS:
		if not by_section[section].is_empty():
			result.append({"title_key": "SHOP.SECTION_" + String(section).to_upper(), "item_ids": by_section[section]})
	return result


## Preço do item, ou -1 se a loja não o vende (ou ele saiu do conteúdo).
static func price_of(id: StringName) -> int:
	if not ContentDB.has_item(id):
		return -1
	var config := BalanceConfig.current()
	var price := -1
	if config.shop_adornments.has(id):
		price = config.adornment_price
	elif config.shop_prices.has(id):
		price = int(config.shop_prices[id])
	return price if price > 0 else -1


## Quantos do item o jogador tem.
static func owned(data: PlayerData, id: StringName) -> int:
	if data == null or data.inventory == null or not ContentDB.has_item(id):
		return 0
	return data.inventory.count_of(ContentDB.item(id))


## Quantas moedas faltam para o item (0 se o saldo cobre).
static func missing_coins(data: PlayerData, id: StringName) -> int:
	return maxi(0, price_of(id) - Economy.coins(data))


## "" se a compra pode ser feita; senão, a chave do motivo.
static func buy_error(data: PlayerData, id: StringName) -> String:
	if data == null or data.inventory == null or price_of(id) < 0:
		return ERR_NOT_SOLD
	var item := ContentDB.item(id)
	if item is KeyItemData and owned(data, id) > 0:
		return ERR_OWNED
	if owned(data, id) >= item.max_stack:
		return ERR_STACK_FULL
	if not Economy.can_afford(price_of(id), data):
		return ERR_NO_COINS
	return ""


## Compra 1 unidade. Devolve "" ou a chave do motivo; a recusa não muda nada.
static func buy(data: PlayerData, id: StringName) -> String:
	var error := buy_error(data, id)
	if error != "":
		return error
	if not Economy.spend(price_of(id), data):
		return ERR_NO_COINS
	data.inventory.add_item(ContentDB.item(id), 1)
	GameEvents.inventory_changed.emit()
	return ""
