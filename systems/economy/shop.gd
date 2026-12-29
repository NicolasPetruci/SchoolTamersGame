class_name Shop
extends RefCounted
## Regra das lojas (Stories 4.9, 5.5 e 9.11): estoque, preços, a compra e a venda.
## Só static; o dinheiro é do autoload Economy. Sem `stock`, vale a loja do Teo
## (estoque e preços do BalanceConfig); com ele, a loja da região, que também
## vende ovos. As duas compram do jogador qualquer item que tenha preço, pelo mesmo
## valor. A tenda da Provação não usa esta regra: ela não compra nada.

const RegionShopScript := preload("res://resources/region/region_shop_data.gd")

const ERR_NO_COINS := "SHOP.ERR_NO_COINS"
const ERR_OWNED := "SHOP.ERR_OWNED"
const ERR_STACK_FULL := "SHOP.ERR_STACK_FULL"
const ERR_NOT_SOLD := "SHOP.ERR_NOT_SOLD"
## O mesmo, numa loja de região (o texto do outro fala do Teo).
const ERR_NOT_SOLD_HERE := "SHOP.ERR_NOT_SOLD_HERE"
## Recusas da venda (Story 9.11).
const ERR_SELL_KEY := "SHOP.SELL_ERR_KEY"
const ERR_SELL_NO_PRICE := "SHOP.SELL_ERR_NO_PRICE"
const ERR_SELL_MISSION := "SHOP.SELL_ERR_MISSION"
const ERR_SELL_AMOUNT := "SHOP.SELL_ERR_AMOUNT"
## A peça vestida nem está na bolsa; a tela a mostra para dizer por que não sai.
const ERR_SELL_EQUIPPED := "SHOP.SELL_ERR_EQUIPPED"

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


# --- Venda (Story 9.11) ---

## Quanto se ganha por unidade, ou -1 se não se vende: item-chave, ou item que
## loja nenhuma vende. Sai do MENOR preço cheio do item entre as lojas: o preço de
## amigo não faz o jogador vender por menos. Nunca passa do que ele mesmo pagaria,
## para não haver lucro indo de uma loja à outra.
static func sell_price(data: PlayerData, id: StringName) -> int:
	if not ContentDB.has_item(id) or ContentDB.item(id) is KeyItemData:
		return -1
	var lowest := -1
	var cheapest_buy := -1
	for stock in _all_stocks():
		var price := price_of(id, stock)
		if price <= 0:
			continue
		var buy_price := final_price(data, id, stock)
		lowest = price if lowest < 0 else mini(lowest, price)
		cheapest_buy = buy_price if cheapest_buy < 0 else mini(cheapest_buy, buy_price)
	if lowest < 0:
		return -1
	var value := mini(floori(lowest * clampf(BalanceConfig.current().sell_price_factor, 0.0, 1.0)), cheapest_buy)
	return value if value > 0 else -1


## Quantas unidades uma missão em andamento ainda vai cobrar: entrega de morador
## ou presente da missão de grau.
static func reserved(data: PlayerData, id: StringName) -> int:
	if data == null:
		return 0
	var total := 0
	for quest in ContentDB.quests():
		if quest.kind == QuestData.Kind.DELIVER and quest.item_id == id \
				and Quests.state_of(quest.id, data) == QuestState.State.ACTIVE:
			total += quest.needed()
	for npc in ContentDB.npcs():
		if not Friendship.mission_in_progress(npc, data):
			continue
		var mission := Friendship.mission_of(npc, data)
		if mission.kind == Friendship.MissionScript.Kind.PRESENTE and mission.item_id == id:
			total += mission.amount
	return total


## Quantas unidades da bolsa podem sair agora. A vestida não conta: equipar a tira
## da bolsa.
static func sellable_count(data: PlayerData, id: StringName) -> int:
	if sell_price(data, id) < 0:
		return 0
	return maxi(0, owned(data, id) - reserved(data, id))


## "" se `amount` unidades podem ser vendidas; senão, a chave do motivo.
static func sell_error(data: PlayerData, id: StringName, amount: int = 1) -> String:
	if owned(data, id) <= 0 or amount <= 0:
		return ERR_SELL_AMOUNT
	if ContentDB.item(id) is KeyItemData:
		return ERR_SELL_KEY
	if sell_price(data, id) < 0:
		return ERR_SELL_NO_PRICE
	if amount > sellable_count(data, id):
		return ERR_SELL_MISSION if reserved(data, id) > 0 else ERR_SELL_AMOUNT
	return ""


## Vende `amount` unidades: saem da bolsa e as moedas entram, tudo ou nada.
## Devolve "" ou a chave do motivo; a recusa não muda nada.
static func sell(data: PlayerData, id: StringName, amount: int = 1) -> String:
	var error := sell_error(data, id, amount)
	if error != "":
		return error
	var total := sell_price(data, id) * amount
	var item := ContentDB.item(id)
	## Uma a uma: um save antigo pode ter o item em mais de uma pilha.
	for i in amount:
		data.inventory.remove_item(item)
	Economy.add_coins(total, data)
	GameEvents.inventory_changed.emit()
	return ""


## Os ids do que há na bolsa, sem repetir: cura, gerais e chave.
static func bag_ids(data: PlayerData) -> Array[StringName]:
	var ids: Array[StringName] = []
	if data == null or data.inventory == null:
		return ids
	for list in [data.inventory.healing_items, data.inventory.general_items, data.inventory.key_items]:
		for stack: ItemStackData in list:
			if stack.item == null or stack.quantity <= 0:
				continue
			var id := stack.item.id
			if ContentDB.has_item(id) and not ids.has(id):
				ids.append(id)
	return ids


## Id -> quantas peças vestidas pelo aluno e pelas criaturas do time e do estábulo.
static func equipped_items(data: PlayerData) -> Dictionary:
	var result := {}
	if data == null or data.inventory == null:
		return result
	var holders: Array[Resource] = [data.student]
	holders.append_array(data.inventory.tamed_creatures)
	holders.append_array(data.inventory.stable_creatures)
	for holder in holders:
		if holder == null:
			continue
		for slot in EquipmentService.slots_of(holder):
			var piece := EquipmentService.equipped(holder, slot)
			if piece != null:
				result[piece.id] = int(result.get(piece.id, 0)) + 1
	return result


## Todas as lojas do jogo: a do Teo (nulo) e a de cada região, aberta ou não.
static func _all_stocks() -> Array[RegionShopScript]:
	var stocks: Array[RegionShopScript] = [null]
	for region in ContentDB.regions():
		if region.shop != null:
			stocks.append(region.shop)
	return stocks
