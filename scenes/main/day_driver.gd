class_name DayDriver
extends RefCounted
## Comandos de debug do dia e do ovo no overworld (Story 3.2). O main.gd (só no
## solo) chama next_day pela tecla N, give_egg pela G e give_adornment pela H
## (Story 3.3). Desde a Story 4.2 o tempo é do autoload Calendar, que também
## conta os ovos; aqui não há mais contagem.


## Passa um dia (manhã do dia seguinte, passando por todos os períodos) e
## devolve o dia novo. O Calendar emite os sinais e conta os ovos uma vez.
static func next_day(data: PlayerData) -> int:
	return Calendar.advance_to_next_day(data)


## Ovo de debug (fonte de ovos até os ninhos e drops do Epic 5): a espécie
## `index` (em ciclo) entre as que têm ovo.
static func give_egg(data: PlayerData, index: int) -> EggState:
	Hatchery.ensure_state(data)
	var ids := StarterEggs.EGG_SPECIES
	var egg := EggFactory.from_species(ids[posmod(index, ids.size())])
	Hatchery.add_egg(data.hatchery, egg)
	return egg


## Adorno de debug (Story 3.3; a loja é da 4.9): o adorno `index` (em ciclo)
## do ContentDB vai para a bolsa. null sem jogador ou sem adornos.
static func give_adornment(data: PlayerData, index: int) -> AdornmentData:
	var ids := ContentDB.adornment_ids()
	if data == null or ids.is_empty():
		return null
	var adornment := ContentDB.adornment(ids[posmod(index, ids.size())])
	data.inventory.add_item(adornment)
	return adornment
