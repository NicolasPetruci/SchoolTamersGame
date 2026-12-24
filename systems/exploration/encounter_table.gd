class_name EncounterTable
extends RefCounted
## Sorteio do encontro escondido (Story 5.2): a cada célula nova de mato, uma
## rolagem de chance e, se veio, uma de espécie entre as do período. A folga
## entre encontros é da região, que sabe onde o aluno pisou.
##
## Puro: o RNG vem de quem chama (no jogo, Dice.world).


## A espécie do encontro, ou &"" quando não veio nenhum.
static func roll(ecosystem: EcosystemData, period: int, rng: RandomNumberGenerator, config: BalanceConfig = null) -> StringName:
	if config == null:
		config = BalanceConfig.current()
	var chance := config.encounter_chance_per_cell
	var value := rng.randf()
	## O randf inclui o 1.0: a chance cheia não depende dele.
	if chance <= 0.0 or (chance < 1.0 and value >= chance):
		return &""
	return pick_species(ecosystem, period, rng)


## Uma das espécies do período, todas com o mesmo peso. Sem nenhuma: &"".
static func pick_species(ecosystem: EcosystemData, period: int, rng: RandomNumberGenerator) -> StringName:
	if ecosystem == null:
		return &""
	var options := ecosystem.species_for(period)
	if options.is_empty():
		return &""
	return options[rng.randi_range(0, options.size() - 1)]
