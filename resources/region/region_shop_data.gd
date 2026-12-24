class_name RegionShopData
extends Resource
## Estoque e preços da loja de uma região (Story 5.5, FR54). Os preços moram aqui,
## e não no BalanceConfig, porque são da região. Só dados e consultas puras; a
## regra da compra é do `Shop`.

const EGGS_TITLE_KEY := "SHOP.SECTION_EGGS"

## Chave de tradução do título da tela.
@export var title_key: String = ""
## Seções na ordem da tela: {"title_key": String, "prices": {id de item -> preço}}.
@export var sections: Array[Dictionary] = []
## Id de espécie -> preço do ovo. A seção dos ovos vem por último.
@export var egg_prices: Dictionary = {}


## Preço do item aqui, ou -1 se a região não o vende.
func item_price(id: StringName) -> int:
	for section in sections:
		var prices: Dictionary = section.get("prices", {})
		if prices.has(id):
			return int(prices[id])
	return -1


## Preço do ovo da espécie, ou -1 se a região não o vende.
func egg_price(species_id: StringName) -> int:
	return int(egg_prices.get(species_id, -1))
