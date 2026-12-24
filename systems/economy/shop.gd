class_name Shop
extends RefCounted
## Regra das lojas (Stories 4.9 e 5.5): estoque, preços e a compra. Só static; a
## cobrança é do autoload Economy. Não há venda. Sem `stock`, vale a loja do Teo
## (estoque e preços do BalanceConfig); com ele, a loja da região, que também
## vende ovos.

const RegionShopScript := preload("res://resources/region/region_shop_data.gd")

const ERR_NO_COINS := "SHOP.ERR_NO_COINS"
const ERR_OWNED := "SHOP.ERR_OWNED"
const ERR_STACK_FULL := "SHOP.ERR_STACK_FULL"
const ERR_NOT_SOLD := "SHOP.ERR_NOT_SOLD"
## O mesmo, numa loja de região (o texto do outro fala do Teo).
const ERR_NOT_SOLD_HERE := "SHOP.ERR_NOT_SOLD_HERE"

## Seções na ordem da tela; "basics" recebe os adornos e o que não tiver seção.
const SECTION_IDS: Array[StringName] = [&"food", &"drinks", &"potions", &"maps", &"basics"]


## [{title_key: String, item_ids: Array[StringName]}], só com o que está à venda;
## seção vazia não entra. A seção dos ovos da região vem por último, marcada com
## `eggs`, e os ids dela são de espécie.
static func sections(stock: RegionShopScript = null) -> Array[Dictionary]:
	if stock != null:
		return _region_sections(stock)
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


static func _region_sections(stock: RegionShopScript) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for section: Dictionary in stock.sections:
		var ids: Array[StringName] = []
		for key in section.get("prices", {}):
			if price_of(StringName(key), stock) > 0:
				ids.append(StringName(key))
		if not ids.is_empty():
			result.append({"title_key": str(section.get("title_key", "")), "item_ids": ids})
	var eggs: Array[StringName] = []
	for key in stock.egg_prices:
		if egg_price_of(StringName(key), stock) > 0:
			eggs.append(StringName(key))
	if not eggs.is_empty():
		result.append({"title_key": RegionShopScript.EGGS_TITLE_KEY, "item_ids": eggs, "eggs": true})
	return result


## Preço do item, ou -1 se a loja não o vende (ou ele saiu do conteúdo).
static func price_of(id: StringName, stock: RegionShopScript = null) -> int:
	if not ContentDB.has_item(id):
		return -1
	var price := -1
	if stock != null:
		price = stock.item_price(id)
	else:
		var config := BalanceConfig.current()
		if config.shop_adornments.has(id):
			price = config.adornment_price
		elif config.shop_prices.has(id):
			price = int(config.shop_prices[id])
	return price if price > 0 else -1


## O que este jogador paga: a loja do Teo dá o preço de amigo (Story 6.3); as
## de região, não.
static func final_price(data: PlayerData, id: StringName, stock: RegionShopScript = null) -> int:
	var price := price_of(id, stock)
	if price > 0 and stock == null and Friendship.has_service(FriendshipRules.SERVICE_SHOP_DISCOUNT, data):
		return FriendshipRules.discounted(price)
	return price


## Quantos do item o jogador tem.
static func owned(data: PlayerData, id: StringName) -> int:
	if data == null or data.inventory == null or not ContentDB.has_item(id):
		return 0
	return data.inventory.count_of(ContentDB.item(id))


## Quantas moedas faltam para o item (0 se o saldo cobre).
static func missing_coins(data: PlayerData, id: StringName, stock: RegionShopScript = null) -> int:
	return maxi(0, final_price(data, id, stock) - Economy.coins(data))


## "" se a compra pode ser feita; senão, a chave do motivo.
static func buy_error(data: PlayerData, id: StringName, stock: RegionShopScript = null) -> String:
	if data == null or data.inventory == null or price_of(id, stock) < 0:
		return ERR_NOT_SOLD if stock == null else ERR_NOT_SOLD_HERE
	var item := ContentDB.item(id)
	if item is KeyItemData and owned(data, id) > 0:
		return ERR_OWNED
	if owned(data, id) >= item.max_stack:
		return ERR_STACK_FULL
	if not Economy.can_afford(final_price(data, id, stock), data):
		return ERR_NO_COINS
	return ""


## Compra 1 unidade. Devolve "" ou a chave do motivo; a recusa não muda nada.
static func buy(data: PlayerData, id: StringName, stock: RegionShopScript = null) -> String:
	var error := buy_error(data, id, stock)
	if error != "":
		return error
	if not Economy.spend(final_price(data, id, stock), data):
		return ERR_NO_COINS
	data.inventory.add_item(ContentDB.item(id), 1)
	GameEvents.inventory_changed.emit()
	return ""


# --- Ovos (Story 5.5) ---

## Preço do ovo, ou -1 se a loja não o vende ou a espécie não choca.
static func egg_price_of(species_id: StringName, stock: RegionShopScript) -> int:
	if stock == null or not ContentDB.has_species(species_id) or ContentDB.species(species_id).hatch_days <= 0:
		return -1
	var price := stock.egg_price(species_id)
	return price if price > 0 else -1


## Ovos da espécie que o jogador tem, na incubadora ou esperando por uma.
static func owned_eggs(data: PlayerData, species_id: StringName) -> int:
	if data == null or data.hatchery == null:
		return 0
	var count := 0
	for egg in data.hatchery.eggs:
		if egg.species_id == species_id:
			count += 1
	return count


static func missing_egg_coins(data: PlayerData, species_id: StringName, stock: RegionShopScript) -> int:
	return maxi(0, egg_price_of(species_id, stock) - Economy.coins(data))


## "" se o ovo pode ser comprado; senão, a chave do motivo. Não há limite de ovos.
static func egg_buy_error(data: PlayerData, species_id: StringName, stock: RegionShopScript) -> String:
	if data == null or egg_price_of(species_id, stock) < 0:
		return ERR_NOT_SOLD_HERE
	if not Economy.can_afford(egg_price_of(species_id, stock), data):
		return ERR_NO_COINS
	return ""


## Compra um ovo, que entra direto na lista da incubadora. O ovo é criado antes de
## cobrar: se não nascer, as moedas ficam.
static func buy_egg(data: PlayerData, species_id: StringName, stock: RegionShopScript) -> String:
	var error := egg_buy_error(data, species_id, stock)
	if error != "":
		return error
	var egg := EggFactory.from_species(species_id)
	if egg == null:
		return ERR_NOT_SOLD_HERE
	if not Economy.spend(egg_price_of(species_id, stock), data):
		return ERR_NO_COINS
	Hatchery.ensure_state(data)
	Hatchery.add_egg(data.hatchery, egg)
	GameEvents.egg_found.emit(egg, &"shop")
	return ""
