class_name EncounterBuilder
extends RefCounted
## Time inimigo de um encontro selvagem (Story 1.11, FR15): no máximo
## `max_wild_enemies` (4); ninhada (`litter_chance`, 1d`litter_die` = 1d4
## cópias da mesma espécie, dentro do teto, vida de cada cópia dividida pelo
## tamanho da ninhada; os extras do misto ficam com vida cheia); grupo
## misto (`mixed_group_chance`, 1d`mixed_group_extra_die` de OUTRAS espécies
## do pool, dentro do teto). Os números do misto são provisórios (GDD: "a
## composição dos grupos mistos fica para o balanceamento").
##
## Puro: o RNG vem de quem chama (no jogo, Dice.world). Ordem das rolagens:
## ninhada (randf; se veio, o dado da ninhada); depois o misto (randf, dado
## de extras, uma escolha por extra) — o randf do misto só é gasto se ainda
## couber alguém e o pool tiver outra espécie. Espécie desconhecida: time
## vazio (quem chama decide o que fazer).
##
## `extras_pool` é de onde saem os acompanhantes do misto (o encontro escondido
## passa só as espécies do período, Story 5.2). Vazio = o pool selvagem do
## BalanceConfig. A ordem das rolagens não muda.


static func build(species_id: StringName, rng: RandomNumberGenerator, config: BalanceConfig = null, extras_pool: Array[StringName] = []) -> Array[CreatureData]:
	if config == null:
		config = BalanceConfig.current()
	var team: Array[CreatureData] = []
	var limit := maxi(1, config.max_wild_enemies)

	var count := 1
	if rng.randf() < config.litter_chance:
		count = mini(rng.randi_range(1, maxi(1, config.litter_die)), limit)
	for i in count:
		var copy := CreatureFactory.from_species(species_id)
		if copy == null:
			return team
		if count > 1:
			copy.vida.max_value = maxi(1, copy.vida.max_value / count)
			copy.vida.current_value = copy.vida.max_value
		team.append(copy)

	var others: Array[StringName] = []
	var pool := config.wild_species_pool if extras_pool.is_empty() else extras_pool
	for id in pool:
		if id != species_id and not others.has(id):
			others.append(id)
	if team.size() < limit and not others.is_empty() and rng.randf() < config.mixed_group_chance:
		var extras := mini(rng.randi_range(1, maxi(1, config.mixed_group_extra_die)), limit - team.size())
		for i in extras:
			var other := CreatureFactory.from_species(others[rng.randi_range(0, others.size() - 1)])
			if other != null:
				team.append(other)
	return team
