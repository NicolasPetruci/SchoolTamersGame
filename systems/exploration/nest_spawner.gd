class_name NestSpawner
extends RefCounted
## Ninhos da região (Story 5.3, FR43): quando cada um tem ovo e o que sai dele.
## O estado é só o dia da colheita (PlayerData.nests_taken); o dia de hoje vem do
## calendário do jogador. Só static e sem nó: o RNG vem de quem chama (no jogo,
## Dice.world).


static func is_full(player: PlayerData, nest_id: StringName) -> bool:
	return days_left(player, nest_id) == 0


## Dias que faltam para o ninho ter ovo; 0 = cheio. Colheita num dia que ainda
## não chegou (save mexido) não conta, para o ninho não travar vazio.
static func days_left(player: PlayerData, nest_id: StringName) -> int:
	if player == null or player.calendar == null or not player.nests_taken.has(nest_id):
		return 0
	var taken: int = player.nests_taken[nest_id]
	var today := player.calendar.day
	if taken > today:
		return 0
	return maxi(0, taken + BalanceConfig.current().nest_refill_days - today)


## Colhe o ninho: um ovo de uma espécie do ecossistema, todas com o mesmo peso,
## já na lista da incubadora. null (sem mudar nada) se o ninho está vazio ou
## nenhuma espécie põe ovo.
static func take(player: PlayerData, nest_id: StringName, ecosystem: EcosystemData, rng: RandomNumberGenerator) -> EggState:
	if player == null or ecosystem == null or nest_id == &"":
		return null
	Hatchery.ensure_state(player)
	if not is_full(player, nest_id):
		return null
	var options: Array[StringName] = []
	for id in ecosystem.all_species():
		if ContentDB.has_species(id) and ContentDB.species(id).hatch_days > 0:
			options.append(id)
	if options.is_empty():
		return null
	var egg := EggFactory.from_species(options[rng.randi_range(0, options.size() - 1)])
	Hatchery.add_egg(player.hatchery, egg)
	player.nests_taken[nest_id] = player.calendar.day
	GameEvents.egg_found.emit(egg, &"nest")
	return egg
