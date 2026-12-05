class_name CombatRules
extends RefCounted
## Regras puras de combate (GDD FR2-FR4): acerto, esquiva, defesa, críticos e
## iniciativa. Sem nó, sem log e sem dado: quem chama rola e passa os
## números, para que as regras possam ser testadas com valores fixos.
##
## Quem chama rola o dado só quando a regra precisa dele (ex.: o d20 de
## defesa só existe se o alvo tem esquiva e está defendendo). Assim a
## sequência de rolagens de um combate não muda e o mesmo seed reproduz a luta.

const HEIGHT_TO_HIT_MODIFIER := 5
const NATURAL_CRITICAL := 20
const NATURAL_FUMBLE := 1


## 20 natural do atacante (ou do defensor, que bloqueia). As consequências
## ficam com cada ação: no ataque, dano ×2 sem gastar o custo; na fuga, foge.
static func is_critical(natural: int) -> bool:
	return natural == NATURAL_CRITICAL


## 1 natural. As consequências ficam com cada ação: ataque único dá
## contra-ataque e gasta o custo; ataque em área só falha e gasta o custo;
## defesa deixa o golpe acertar; fuga dá ataque garantido ao inimigo.
static func is_fumble(natural: int) -> bool:
	return natural == NATURAL_FUMBLE


## Altura só conta entre células coladas: atacar de baixo para cima dá -5,
## de cima para baixo dá +5.
static func height_to_hit_modifier(attacker_height: int, target_height: int, adjacent: bool) -> int:
	if not adjacent:
		return 0
	var diff := target_height - attacker_height
	if diff > 0:
		return -HEIGHT_TO_HIT_MODIFIER
	elif diff < 0:
		return HEIGHT_TO_HIT_MODIFIER
	return 0


## Iniciativa = 1d20 + Sentidos.
static func initiative(natural: int, sentidos: int) -> int:
	return natural + sentidos


## Ordena por iniciativa, do maior para o menor. `get_initiative` lê a
## iniciativa de cada elemento.
static func sort_by_initiative(items: Array, get_initiative: Callable) -> Array:
	var ordered := items.duplicate()
	ordered.sort_custom(func(a, b): return get_initiative.call(a) > get_initiative.call(b))
	return ordered


## Decide se um ataque acerta.
## - attack_bonus: atributo + altura + Abençoar (o chamador soma).
## - defense_natural: d20 do defensor; só é lido quando `defending` é true e
##   o alvo ainda tem esquiva.
## Devolve {hit, dodge_used, reason}; reason é um de &"no_dodges",
## &"defense_fumble", &"perfect_block", &"opposed" ou &"dodge_class".
static func resolve_hit(natural: int, attack_bonus: int, dodges_remaining: int, dodge_class: int, defending: bool, defense_natural: int, resistencia: int) -> Dictionary:
	if dodges_remaining <= 0:
		return {"hit": true, "dodge_used": false, "reason": &"no_dodges"}

	var atk_roll := natural + attack_bonus
	if defending:
		if is_fumble(defense_natural):
			return {"hit": true, "dodge_used": true, "reason": &"defense_fumble"}
		if is_critical(defense_natural):
			return {"hit": false, "dodge_used": true, "reason": &"perfect_block"}
		return {"hit": atk_roll >= defense_natural + resistencia, "dodge_used": true, "reason": &"opposed"}
	return {"hit": atk_roll >= dodge_class, "dodge_used": true, "reason": &"dodge_class"}



## Defesa Rápida do aluno (Story 2.5, GDD M1): teste oposto 1d20 + atributo do
## aluno contra o acerto total do inimigo. 20 natural sempre vence e 1 sempre
## perde (como a defesa das criaturas); fora isso o aluno precisa de total
## MAIOR: o empate é do atacante, como no resolve_hit (>=).
static func quick_defense_wins(defense_natural: int, defense_total: int, attack_total: int) -> bool:
	if is_critical(defense_natural):
		return true
	if is_fumble(defense_natural):
		return false
	return defense_total > attack_total

# --- Dano (Story 1.3, FR5/FR6) ---

## Dano do ataque básico: o atributo, no mínimo 1.
static func basic_damage(attribute: int) -> int:
	return attribute if attribute > 0 else 1


## Dano de Técnica/Magia: 1d(dado) + max(atributo, 0). Quem chama rola o dado.
static func technique_damage(natural_die: int, attribute: int) -> int:
	return natural_die + maxi(attribute, 0)


## Resolve o dano de um golpe que acertou, na ordem do FR5:
##   tipo arcano -> Defesas -> matriz de tipos -> (round, mínimo 1) -> crítico -> altura -> fúria.
## Puro: não lê nó, não rola dado, não escreve log. `ctx` (chaves ausentes =
## neutro): base, has_damage_type, damage_type, attacker_affinities,
## defender_affinities, reforco_percent, defense_halvings, specific_blocks,
## vulnerability, defender_is_rei_do_fim, attacker_types, defender_types,
## critical, height_advantage, rage_bonus_percent.
## Devolve {damage, reflect, nullified, immune, rage_triggered, steps}; `steps`
## é a conta em dados ({step: StringName, mult: float}) para o log e para a
## conta na tela (Story 1.6).
## Efeito colateral fica com quem chama: se `rage_triggered`, o alvo (Rei do
## Fim) acumula fúria (ver combat.gd:_resolve_damage).
static func resolve_damage(ctx: Dictionary) -> Dictionary:
	var base: int = ctx.get("base", 0)
	var steps: Array = []
	var result := {"damage": 0, "reflect": 0, "nullified": false, "immune": false, "rage_triggered": false, "steps": steps}
	var mult := 1.0

	if ctx.get("has_damage_type", false):
		## Defesa Específica primeiro: o golpe bloqueado não chega a interagir
		## com o alvo (sem Resiste/reflexo, sem fúria do Rei do Fim, sem Reforço).
		if ctx.get("specific_blocks", false):
			steps.append({"step": &"specific", "mult": 0.0})
			result.nullified = true
			return result

		var damage_type: DamageType.Type = ctx.get("damage_type", DamageType.Type.DILACERANTE)
		var reforco: int = ctx.get("reforco_percent", 0)

		if DamageType.category_of(damage_type) == DamageType.Category.ARCANO:
			if ctx.get("attacker_affinities", []).has(damage_type):
				mult *= 1.25
				steps.append({"step": &"same_type", "mult": 1.25})
			if reforco > 0:
				mult *= 1.0 + reforco / 100.0
				steps.append({"step": &"reforco", "mult": 1.0 + reforco / 100.0, "percent": reforco})

			var relation := defender_arcane_relation(ctx.get("defender_affinities", []), damage_type)
			if relation == DamageType.ArcaneRelation.FRAQUEZA and ctx.get("defender_is_rei_do_fim", false):
				## Rei do Fim: a Fraqueza vira Anula e o alvo acumula fúria.
				relation = DamageType.ArcaneRelation.ANULA
				result.rage_triggered = true
				steps.append({"step": &"rei_do_fim", "mult": 0.0})
			match relation:
				DamageType.ArcaneRelation.ANULA:
					steps.append({"step": &"anula", "mult": 0.0})
					result.nullified = true
					return result
				DamageType.ArcaneRelation.RESISTE:
					## Reflexo de 2× calculado ANTES do ×0,5 (regra do protótipo).
					result.reflect = maxi(1, int(round(base * mult))) * 2
					mult *= 0.5
					steps.append({"step": &"resiste", "mult": 0.5})
				DamageType.ArcaneRelation.FRAQUEZA:
					## SoH: Fraqueza = recebe o dobro, sem reflexo (decision-log 2026-11-28).
					mult *= 2.0
					steps.append({"step": &"fraqueza", "mult": 2.0})
		elif reforco > 0:
			mult *= 1.0 + reforco / 100.0
			steps.append({"step": &"reforco", "mult": 1.0 + reforco / 100.0, "percent": reforco})

		## Defesas: ×0,5 por Defesa da categoria e a Fraqueza de categoria (efeito).
		## (A Defesa Específica, que anula, já foi checada no começo.)
		var halvings: int = ctx.get("defense_halvings", 0)
		if halvings > 0:
			mult *= pow(0.5, halvings)
			steps.append({"step": &"defense", "mult": pow(0.5, halvings), "count": halvings})
		var vulnerability: float = ctx.get("vulnerability", 1.0)
		if vulnerability != 1.0:
			mult *= vulnerability
			steps.append({"step": &"vulnerability", "mult": vulnerability})

	var type_mult := CreatureType.attack_multiplier(ctx.get("attacker_types", []), ctx.get("defender_types", []))
	if type_mult == 0.0:
		steps.append({"step": &"immune", "mult": 0.0})
		result.immune = true
		## Golpe que não fere o alvo não tem o que refletir.
		result.reflect = 0
		return result
	if type_mult != 1.0:
		mult *= type_mult
		steps.append({"step": &"type_matrix", "mult": type_mult})

	var damage := maxi(1, int(round(base * mult)))
	if ctx.get("critical", false):
		damage *= 2
		steps.append({"step": &"critical", "mult": 2.0})
	if ctx.get("height_advantage", false):
		damage *= 2
		steps.append({"step": &"height", "mult": 2.0})
	var rage: float = ctx.get("rage_bonus_percent", 0.0)
	if rage > 0.0:
		damage = maxi(1, int(round(damage * (1.0 + rage))))
		steps.append({"step": &"rage", "mult": 1.0 + rage})
	result.damage = damage
	return result


## Relação arcana do defensor contra o tipo do ataque: a primeira afinidade
## que não é Igualdade (não empilha reduções de duas afinidades).
static func defender_arcane_relation(defender_affinities: Array, attack_type: DamageType.Type) -> DamageType.ArcaneRelation:
	for defender_type in defender_affinities:
		var relation := DamageType.get_arcane_relation(defender_type, attack_type)
		if relation != DamageType.ArcaneRelation.IGUALDADE:
			return relation
	return DamageType.ArcaneRelation.IGUALDADE
