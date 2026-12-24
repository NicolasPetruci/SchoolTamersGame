class_name EggDrop
extends RefCounted
## Sexo da criatura selvagem e o ovo que a fêmea derrotada pode deixar (Story
## 5.3, FR27). Só static e sem nó; o RNG vem de quem chama (o sexo usa o
## Dice.world, a rolagem do ovo o RNG do combate).

const DIE := 100


## Uma rolagem por criatura, na ordem do grupo.
static func assign_sexes(team: Array[CreatureData], rng: RandomNumberGenerator, config: BalanceConfig = null) -> void:
	if config == null:
		config = BalanceConfig.current()
	for creature in team:
		var female := rng.randf() < config.wild_female_chance
		creature.sex = CreatureData.Sex.FEMALE if female else CreatureData.Sex.MALE


## 1d100 contra a chance da espécie: {natural, chance, success}.
static func roll(creature: CreatureData, rng: RandomNumberGenerator) -> Dictionary:
	var natural := rng.randi_range(1, DIE)
	var chance := creature.egg_drop_chance
	return {"natural": natural, "chance": chance, "success": natural <= chance}


## Põe na incubadora um ovo por espécie que deixou ovo; devolve os que entraram.
static func grant(player: PlayerData, species_ids: Array[StringName]) -> Array[EggState]:
	var eggs: Array[EggState] = []
	if player == null:
		return eggs
	Hatchery.ensure_state(player)
	for id in species_ids:
		var egg := EggFactory.from_species(id)
		if egg == null:
			continue
		Hatchery.add_egg(player.hatchery, egg)
		GameEvents.egg_found.emit(egg, &"drop")
		eggs.append(egg)
	return eggs
