class_name XpCurve
extends RefCounted
## Curva de XP das criaturas e XP de vitória (Story 3.5, FR31, A10). Regra
## pura: os números vêm do BalanceConfig, que pode ser passado (testes) ou é o
## atual do jogo.
## Chegar ao nível N exige fator·N·(N−1) de XP acumulada (fator 50: Nv 2 = 100,
## Nv 5 = 1000, Nv 30 = 43500), então passar do N ao N+1 custa 2·fator·N.
## Cada inimigo vencido vale percentual × (nível × fator do inimigo): com 0,1 e
## 100, 10 × o nível dele. O XP da vitória não depende da curva, para que um
## ajuste na curva não mude quanto cada luta rende.


static func _cfg(config: BalanceConfig) -> BalanceConfig:
	return config if config != null else BalanceConfig.current()


## XP acumulada para estar no nível `level` (0 para o nível 1 ou menos).
static func total_for_level(level: int, config: BalanceConfig = null) -> int:
	if level <= 1:
		return 0
	return _cfg(config).creature_xp_curve_factor * level * (level - 1)


## XP que falta do começo do nível `level` até o próximo.
static func to_next_level(level: int, config: BalanceConfig = null) -> int:
	return total_for_level(level + 1, config) - total_for_level(level, config)


## XP que um inimigo de nível `enemy_level` dá ao ser vencido.
static func victory_xp(enemy_level: int, config: BalanceConfig = null) -> int:
	var c := _cfg(config)
	return int(round(c.xp_percent_of_enemy_level * enemy_level * c.enemy_xp_level_factor))


## Save antigo (Story 3.5): o XP era da curva linear velha e pode estar abaixo
## do piso do nível salvo. Sobe o XP até o piso; o nível nunca cai. Devolve
## true se mudou.
static func floor_xp(creature: CreatureData, config: BalanceConfig = null) -> bool:
	if creature == null:
		return false
	var minimum := total_for_level(creature.level, config)
	if creature.current_xp >= minimum:
		return false
	creature.current_xp = minimum
	return true


## Load de save antigo (revisão da 3.5, decisão do Project Lead): XP no piso
## do nível salvo e, se o XP já paga níveis acima (a curva velha pedia mais:
## Nv 2 = 200, hoje 100), sobe agora com Vida, Vigor, pontos e evolução.
## Devolve os níveis ganhos. O nível nunca cai.
static func settle(creature: CreatureData) -> int:
	if creature == null:
		return 0
	floor_xp(creature)
	return creature.add_xp(0)
